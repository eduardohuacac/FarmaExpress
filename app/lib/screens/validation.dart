import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../ocr/ocr_service.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'reservation_detail.dart';

/// Validación de la reserva.
/// - Venta libre: Validación Express (instantánea).
/// - Con receta: la foto se envía al servidor OCR (nitidez + firma/sello + lectura)
///   y luego la revisa el químico-farmacéutico. Si el servidor no responde,
///   se puede continuar en modo simulado.
class ValidationScreen extends StatefulWidget {
  final String patient;
  const ValidationScreen({super.key, required this.patient});
  @override
  State<ValidationScreen> createState() => _ValidationScreenState();
}

class _ValidationScreenState extends State<ValidationScreen> {
  final s = AppState.instance;
  late final bool _rx = s.cartNeedsRx;
  late final Pharmacy _pharmacy = s.cartPharmacy!;
  late final List<CartItem> _items = [...s.cart];

  // Receta real
  File? _image;
  bool _sending = false;
  OcrResult? _result;
  String? _error;

  // Modo simulado (Validación Express o servidor no disponible)
  bool _started = false;
  int _step = 0;

  List<String> get _steps => _rx
      ? [
          'Leyendo la receta (modo simulado)',
          'Verificando paciente, medicamento y vigencia',
          'Preparando el envío a ${_pharmacy.name}',
        ]
      : const [
          'Validación Express: productos de venta libre',
          'Separando los productos en la farmacia',
        ];

  bool get _done => _started && _step >= _steps.length;
  bool get _ocrOk => _result?.ok == true;
  bool get _busy => _sending || (_started && !_done);

  @override
  void initState() {
    super.initState();
    if (!_rx) _startSimulated();
  }

  Future<void> _startSimulated() async {
    setState(() {
      _started = true;
      _error = null;
    });
    for (var i = 0; i < _steps.length; i++) {
      await Future.delayed(Duration(milliseconds: _rx ? 1400 : 1000));
      if (!mounted) return;
      setState(() => _step = i + 1);
    }
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(
          source: source, maxWidth: 2200, imageQuality: 92);
      if (x == null || !mounted) return;
      setState(() {
        _image = File(x.path);
        _result = null;
        _error = null;
      });
    } catch (_) {
      if (mounted) toast(context, 'No se pudo abrir la cámara o la galería');
    }
  }

  Future<void> _send() async {
    final img = _image;
    if (img == null) return;
    setState(() {
      _sending = true;
      _error = null;
      _result = null;
    });
    try {
      final r = await OcrService.validate(img);
      if (!mounted) return;
      setState(() => _result = r);
    } on OcrException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _retake() => setState(() {
        _image = null;
        _result = null;
        _error = null;
      });

  Future<void> _editServer() async {
    final ctrl = TextEditingController(text: OcrConfig.baseUrl);
    final v = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Servidor OCR'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'Dirección de la PC donde corre la API de recetas (misma red Wi-Fi). Ejemplo: http://192.168.1.10:5000',
              style: TextStyle(fontSize: 13, color: FxColors.grey)),
          const SizedBox(height: 12),
          TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: fieldDecoration('URL del servidor')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctrl.text.trim()),
              child: const Text('Guardar')),
        ],
      ),
    );
    ctrl.dispose();
    if (v != null && v.isNotEmpty) {
      OcrConfig.baseUrl = v.endsWith('/') ? v.substring(0, v.length - 1) : v;
      if (mounted) toast(context, 'Servidor OCR: ${OcrConfig.baseUrl}');
    }
  }

  void _confirm() {
    if (s.cart.isEmpty) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    final r = s.createReservation(widget.patient);
    final res = _result;
    r.rxImagePath = _image?.path;
    if (res != null && res.ok) {
      r.ocrId = res.id;
      r.ocrMeds = res.meds;
      r.ocrConfidence = res.confidence;
      r.ocrSharpness = res.sharpness;
      r.ocrDetector = res.detector;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
          builder: (_) => ReservationDetailScreen(r, justCreated: true)),
      (route) => route.isFirst,
    );
  }

  static String _norm(String t) {
    const from = 'áéíóúüñÁÉÍÓÚÜÑ';
    const to = 'aeiouunAEIOUUN';
    final b = StringBuffer();
    for (final ch in t.split('')) {
      final i = from.indexOf(ch);
      b.write(i >= 0 ? to[i] : ch);
    }
    return b.toString().toLowerCase();
  }

  /// ¿El OCR encontró este medicamento en la receta?
  bool _found(Medicine m) {
    final key = _norm(m.name.split(' ').first);
    return (_result?.meds ?? const []).any((d) {
      final n = _norm(d);
      return n.startsWith(key) || key.startsWith(n);
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.fold(0.0, (a, i) => a + i.subtotal);
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_rx ? 'Validación de receta' : 'Validación Express'),
          actions: [
            if (_rx)
              IconButton(
                  tooltip: 'Servidor OCR',
                  onPressed: _busy ? null : _editServer,
                  icon: const Icon(Icons.settings_ethernet)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            _summary(total),
            if (_rx && !_started) ...[
              _attachSection(),
              if (_sending) _sendingCard(),
              if (_error != null) _errorCard(),
              if (_result != null) ..._resultSection(),
            ],
            if (_started) ..._progressSection(),
            const Disclaimer(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: _bottomButton(),
        ),
      ),
    );
  }

  Widget _bottomButton() {
    if (!_rx || _started) {
      return FilledButton.icon(
        onPressed: _done ? _confirm : null,
        icon: const Icon(Icons.qr_code_2),
        label: Text(_done
            ? (_rx ? 'Enviar a la farmacia' : 'Confirmar reserva')
            : 'Validando…'),
      );
    }
    if (_ocrOk) {
      return FilledButton.icon(
        onPressed: _confirm,
        icon: const Icon(Icons.send),
        label: const Text('Enviar a la farmacia'),
      );
    }
    return FilledButton.icon(
      onPressed: _image != null && !_sending && _result == null ? _send : null,
      icon: _sending
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : const Icon(Icons.document_scanner_outlined),
      label: Text(_sending ? 'Validando receta…' : 'Validar receta'),
    );
  }

  Widget _summary(double total) => Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.storefront, color: FxColors.maroon),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_pharmacy.name,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: FxColors.dark)),
            ),
            Text(soles(total),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.maroon)),
          ]),
          const Divider(height: 18),
          for (final i in _items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Expanded(
                  child: Text('${i.qty} × ${i.offer.medicine.name}',
                      style: const TextStyle(color: FxColors.dark)),
                ),
                if (i.offer.medicine.requiresRx)
                  const Icon(Icons.description_outlined,
                      size: 16, color: FxColors.maroon),
              ]),
            ),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.person_outline, size: 16, color: FxColors.grey),
            Text('  Paciente: ${widget.patient}',
                style: const TextStyle(fontSize: 13, color: FxColors.grey)),
          ]),
        ]),
      );

  Widget _attachSection() {
    final img = _image;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionTitle('Adjunta la receta médica'),
      if (img == null)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: cardRadius,
            border: Border.all(color: FxColors.pink, width: 2),
          ),
          child: Column(children: [
            const Icon(Icons.document_scanner_outlined,
                size: 52, color: FxColors.maroon),
            const SizedBox(height: 10),
            const Text('Toma una foto clara de la receta',
                style: TextStyle(fontWeight: FontWeight.w700, color: FxColors.dark)),
            const SizedBox(height: 4),
            const Text(
                'De frente, con buena luz y sin moverte. Deben verse el medicamento, la fecha, la firma y el sello del médico.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: FxColors.grey)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Cámara'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
                ),
              ),
            ]),
          ]),
        )
      else
        Container(
          padding: const EdgeInsets.all(12),
          decoration: cardDecoration(),
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.file(img,
                  height: 240, width: double.infinity, fit: BoxFit.cover),
            ),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.image_outlined, size: 18, color: FxColors.grey),
              const SizedBox(width: 6),
              const Expanded(
                  child: Text('Foto de la receta lista',
                      style: TextStyle(fontWeight: FontWeight.w600))),
              TextButton(
                  onPressed: _busy || _ocrOk ? null : _retake,
                  child: const Text('Cambiar')),
            ]),
          ]),
        ),
    ]);
  }

  Widget _sendingCard() => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(),
        child: const Row(children: [
          SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                  strokeWidth: 2.5, color: FxColors.maroon)),
          SizedBox(width: 14),
          Expanded(
            child: Text(
                'Verificando nitidez, firma y sello, y leyendo la receta… La primera lectura puede tardar hasta un minuto.',
                style: TextStyle(fontSize: 13.5, color: FxColors.dark)),
          ),
        ]),
      );

  Widget _errorCard() => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(color: const Color(0xFFFBEBEB)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.cloud_off, color: FxColors.red),
            SizedBox(width: 8),
            Text('Servidor OCR no disponible',
                style: TextStyle(fontWeight: FontWeight.w700, color: FxColors.red)),
          ]),
          const SizedBox(height: 6),
          Text(_error!, style: const TextStyle(fontSize: 13, color: FxColors.dark)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar')),
            OutlinedButton.icon(
                onPressed: _editServer,
                icon: const Icon(Icons.settings_ethernet),
                label: const Text('Cambiar servidor')),
            TextButton(
                onPressed: _startSimulated,
                child: const Text('Continuar en modo simulado')),
          ]),
        ]),
      );

  List<Widget> _resultSection() {
    final r = _result!;
    if (!r.ok) {
      final blurry = r.state == 'RECHAZADA_CALIDAD' || r.state == 'IMAGEN_INVALIDA';
      return [
        Container(
          margin: const EdgeInsets.only(top: 14),
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(
              color: blurry ? const Color(0xFFFBEBEB) : const Color(0xFFF9EEDA)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(blurry ? Icons.blur_on : Icons.help_outline,
                  color: blurry ? FxColors.red : FxColors.amber),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    blurry ? 'La foto no se puede leer' : 'Receta en duda',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: blurry ? FxColors.red : FxColors.amber)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(r.message, style: const TextStyle(fontSize: 13.5)),
            if (r.sharpness != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Nitidez medida: ${r.sharpness!.toStringAsFixed(1)}',
                    style: const TextStyle(fontSize: 12, color: FxColors.grey)),
              ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _retake,
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Tomar otra foto'),
            ),
          ]),
        ),
      ];
    }
    final rxMeds = [
      for (final i in _items)
        if (i.offer.medicine.requiresRx) i.offer.medicine
    ];
    return [
      const SectionTitle('Resultado de la pre-validación'),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _check(true, 'Foto nítida',
              r.sharpness == null ? null : 'puntaje ${r.sharpness!.toStringAsFixed(1)}'),
          _check(true, 'Firma y sello detectados',
              r.detector == 'yolo' ? 'modelo de visión (YOLO)' : 'modo simulado'),
          _check(true, 'Texto de la receta leído',
              r.confidence == null ? null : 'confianza ${r.confidence!.toStringAsFixed(0)} %'),
          const Divider(height: 20),
          const Text('Medicamentos de tu pedido en la receta',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          for (final m in rxMeds)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                Icon(_found(m) ? Icons.check_circle : Icons.help_outline,
                    size: 18, color: _found(m) ? FxColors.green : FxColors.amber),
                const SizedBox(width: 8),
                Expanded(child: Text(m.name, style: const TextStyle(fontSize: 13.5))),
                Text(_found(m) ? 'leído' : 'lo confirmará el Q.F.',
                    style: TextStyle(
                        fontSize: 12,
                        color: _found(m) ? FxColors.green : FxColors.amber)),
              ]),
            ),
          if (r.meds.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Detectados por OCR: ${r.meds.join(', ')}',
                style: const TextStyle(fontSize: 12, color: FxColors.grey)),
          ],
        ]),
      ),
      Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(color: const Color(0xFFE6F4EC)),
        child: Row(children: [
          const Icon(Icons.verified_user, color: FxColors.green, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
                'Receta pre-validada. Al enviarla, el químico-farmacéutico de ${_pharmacy.name} la revisará (máximo 15 min).',
                style: const TextStyle(fontSize: 13.5, color: FxColors.dark)),
          ),
        ]),
      ),
    ];
  }

  Widget _check(bool ok, String label, String? detail) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(ok ? Icons.check_circle : Icons.cancel,
              size: 20, color: ok ? FxColors.green : FxColors.red),
          const SizedBox(width: 10),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          if (detail != null)
            Text(detail, style: const TextStyle(fontSize: 12, color: FxColors.grey)),
        ]),
      );

  List<Widget> _progressSection() => [
        SectionTitle(_rx ? 'Lectura de la receta' : 'Validando tu reserva'),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardDecoration(),
          child: Column(children: [
            for (var i = 0; i < _steps.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: i < _step
                        ? const Icon(Icons.check_circle, color: FxColors.green)
                        : i == _step
                            ? const Padding(
                                padding: EdgeInsets.all(3),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: FxColors.maroon))
                            : const Icon(Icons.radio_button_unchecked,
                                color: FxColors.grey),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_steps[i],
                        style: TextStyle(
                            color: i <= _step ? FxColors.dark : FxColors.grey,
                            fontWeight:
                                i == _step ? FontWeight.w700 : FontWeight.w500)),
                  ),
                ]),
              ),
          ]),
        ),
        if (_done)
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(16),
            decoration: cardDecoration(color: const Color(0xFFE6F4EC)),
            child: Row(children: [
              const Icon(Icons.verified_user, color: FxColors.green, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _rx
                      ? 'Lectura completada. El químico-farmacéutico de ${_pharmacy.name} revisará la receta y te avisaremos al aprobarla (máximo 15 min).'
                      : 'Productos de venta libre: aprobados al instante.',
                  style: const TextStyle(color: FxColors.dark, fontSize: 13.5),
                ),
              ),
            ]),
          ),
      ];
}
