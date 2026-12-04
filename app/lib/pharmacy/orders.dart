import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../screens/status_ui.dart';
import 'pharmacy_shell.dart';
import 'responsive.dart';

/// Pide el código de la reserva y la marca como entregada.
Future<void> deliverByCode(BuildContext context, Pharmacy p,
    {Reservation? expected}) async {
  final s = AppState.instance;
  final ctrl = TextEditingController();
  String? error;
  final r = await showDialog<Reservation>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: const Text('Entregar pedido'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
                color: FxColors.dark, borderRadius: BorderRadius.circular(12)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.qr_code_scanner, color: Colors.white, size: 40),
              const SizedBox(height: 6),
              Text(
                  expected == null
                      ? 'Cámara simulada: ingresa el código'
                      : 'Cámara simulada: código ${expected.code}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: fieldDecoration('Código de reserva', hint: 'FX-1234')
                .copyWith(errorText: error),
          ),
          if (expected != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => Navigator.of(ctx).pop(expected),
                child: const Text('Simular lectura del QR'),
              ),
            ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final found = s.findByCode(p, ctrl.text);
              if (found == null) {
                setD(() => error = 'No existe una reserva con ese código');
              } else if (found.status != ReservationStatus.lista) {
                setD(() => error =
                    'La reserva está: ${statusInfo(found.status).$1.toLowerCase()}');
              } else if (expected != null && found.code != expected.code) {
                setD(() => error = 'El código no corresponde a este pedido');
              } else {
                Navigator.of(ctx).pop(found);
              }
            },
            child: const Text('Validar código'),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
  if (r == null || !context.mounted) return;
  final ok = await confirmDialog(context, 'Código válido · ${r.code}',
      '${r.clientName} · ${r.units} producto(s) · ${soles(r.total)}.\n¿Confirmas la entrega?',
      ok: 'Entregar');
  if (ok) {
    s.markPicked(r);
    if (context.mounted) toast(context, 'Pedido ${r.code} entregado');
  }
}

class OrdersScreen extends StatelessWidget {
  final Pharmacy p;
  const OrdersScreen(this.p, {super.key});

  /// Pedido abierto en la columna derecha (solo en pantallas anchas).
  static final selected = ValueNotifier<Reservation?>(null);
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ValueListenableBuilder<int>(
      valueListenable: PharmacyShell.ordersTab,
      builder: (context, initial, _) => DefaultTabController(
        key: ValueKey(initial),
        length: 3,
        initialIndex: initial,
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final a = s.byStatus(p, ReservationStatus.porValidar);
            final b = s.byStatus(p, ReservationStatus.lista);
            final c = s
                .reservationsAt(p)
                .where((r) =>
                    r.status != ReservationStatus.porValidar &&
                    r.status != ReservationStatus.lista)
                .take(60)
                .toList();
            return Scaffold(
              appBar: AppBar(
                title: const Text('Reservas'),
                actions: [
                  IconButton(
                    tooltip: 'Entregar con QR',
                    onPressed: () => deliverByCode(context, p),
                    icon: const Icon(Icons.qr_code_scanner),
                  ),
                ],
                bottom: TabBar(
                  labelColor: FxColors.maroon,
                  indicatorColor: FxColors.maroon,
                  tabs: [
                    Tab(text: 'Por validar (${a.length})'),
                    Tab(text: 'Por entregar (${b.length})'),
                    const Tab(text: 'Historial'),
                  ],
                ),
              ),
              body: Builder(builder: (context) {
                final tabs = TabBarView(children: [
                  _list(a, 'No hay recetas pendientes', Icons.task_alt),
                  _list(b, 'No hay pedidos por entregar', Icons.shopping_bag_outlined),
                  _list(c, 'Aún no hay historial', Icons.history),
                ]);
                if (!isWide(context)) return tabs;
                return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(width: 440, child: tabs),
                  const VerticalDivider(width: 1, color: FxColors.line),
                  Expanded(
                    child: ValueListenableBuilder<Reservation?>(
                      valueListenable: selected,
                      builder: (context, r, _) => r == null
                          ? const Center(
                              child: EmptyState(
                                icon: Icons.touch_app_outlined,
                                title: 'Selecciona un pedido',
                                subtitle:
                                    'Aquí verás la receta, los productos y las acciones.',
                              ),
                            )
                          : OrderDetailScreen(r, key: ValueKey(r.code)),
                    ),
                  ),
                ]);
              }),
            );
          },
        ),
      ),
    );
  }

  Widget _list(List<Reservation> list, String empty, IconData icon) =>
      list.isEmpty
          ? ListView(children: [EmptyState(icon: icon, title: empty)])
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [for (final r in list) OrderCard(r)],
            );
}

class OrderCard extends StatelessWidget {
  final Reservation r;
  const OrderCard(this.r, {super.key});
  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = statusInfo(r.status);
    return ValueListenableBuilder<Reservation?>(
      valueListenable: OrdersScreen.selected,
      builder: (context, sel, _) => InkWell(
      borderRadius: cardRadius,
      onTap: () {
        if (isWide(context)) {
          OrdersScreen.selected.value = r;
          PharmacyShell.tab.value = 1;
        } else {
          go(context, OrderDetailScreen(r));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: identical(sel, r) && isWide(context)
            ? cardDecoration(color: FxColors.light)
            : cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(r.code,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.dark)),
            const SizedBox(width: 8),
            if (r.mine) const Pill('App', color: FxColors.blue),
            const Spacer(),
            Text(ago(r.createdAt),
                style: const TextStyle(fontSize: 12, color: FxColors.grey)),
          ]),
          const SizedBox(height: 4),
          Text('${r.clientName} · paciente: ${r.patient}',
              style: const TextStyle(fontSize: 13, color: FxColors.dark)),
          Text(
              r.items
                  .map((i) => '${i.qty}× ${i.offer.medicine.name}')
                  .join(', '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
          const SizedBox(height: 8),
          Row(children: [
            Pill(label, color: color, icon: icon),
            if (r.requiresRx) ...[
              const SizedBox(width: 6),
              const Pill('Con receta',
                  color: FxColors.maroon, icon: Icons.description_outlined),
            ],
            const Spacer(),
            Text(soles(r.total),
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.maroon)),
          ]),
        ]),
      ),
    ),
    );
  }
}

class OrderDetailScreen extends StatefulWidget {
  final Reservation r;
  const OrderDetailScreen(this.r, {super.key});
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _checks = <bool>[false, false, false, false];
  static const _checkLabels = [
    'Receta legible y vigente',
    'Datos del paciente coinciden',
    'Medicamento, dosis y cantidad coinciden',
    'Firma y sello del médico',
  ];
  static const _reasons = [
    'Receta ilegible',
    'Receta vencida',
    'Medicamento o dosis no coinciden',
    'Falta firma o sello del médico',
    'Producto sin stock',
  ];

  Child? get _member {
    if (!widget.r.mine) return null;
    for (final c in AppState.instance.children) {
      if (c.name == widget.r.patient) return c;
    }
    return null;
  }

  Future<void> _reject() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Motivo de la observación'),
        children: [
          for (final m in _reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(m),
              child: Text(m),
            ),
        ],
      ),
    );
    if (reason == null) return;
    AppState.instance.reject(widget.r, reason.toLowerCase());
    if (mounted) toast(context, 'Receta observada: se notificó al cliente');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final r = widget.r;
        final (label, color, icon) = statusInfo(r.status);
        final pending = r.status == ReservationStatus.porValidar;
        final ready = r.status == ReservationStatus.lista;
        final m = _member;
        return Scaffold(
          appBar: AppBar(title: Text('Pedido ${r.code}')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Row(children: [
                Pill(label, color: color, icon: icon),
                const Spacer(),
                Text('${ddmm(r.createdAt)} · ${hhmm(r.createdAt)}',
                    style: const TextStyle(color: FxColors.grey)),
              ]),
              const SectionTitle('Cliente'),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(),
                child: Column(children: [
                  _row('Nombre', r.clientName),
                  _row('Celular', '+51 ${r.clientPhone}'),
                  _row('Paciente', r.patient),
                  if (m != null) ...[
                    _row('Edad', m.ageLabel),
                    if (m.weightKg != null)
                      _row('Peso', '${m.weightKg!.toStringAsFixed(1)} kg'),
                    _row('Alergias', m.allergies.isEmpty ? 'No registradas' : m.allergies),
                    if (m.notes.isNotEmpty) _row('Notas', m.notes),
                  ],
                  if (ready)
                    _row('Recoge hasta',
                        '${relativeDay(r.pickupBefore)}, ${hhmm(r.pickupBefore)}'),
                  if (r.rejectReason != null) _row('Observación', r.rejectReason!),
                ]),
              ),
              const SectionTitle('Productos'),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(),
                child: Column(children: [
                  for (final i in r.items)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        Text('${i.qty} ×  ',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: FxColors.maroon)),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(i.offer.medicine.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: FxColors.dark)),
                                Text(i.offer.medicine.presentation,
                                    style: const TextStyle(
                                        fontSize: 12, color: FxColors.grey)),
                              ]),
                        ),
                        if (i.offer.medicine.requiresRx)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.description_outlined,
                                size: 16, color: FxColors.maroon),
                          ),
                        Text(soles(i.subtotal)),
                      ]),
                    ),
                  const Divider(height: 18),
                  Row(children: [
                    const Expanded(
                        child: Text('Total',
                            style: TextStyle(fontWeight: FontWeight.w800))),
                    Text(soles(r.total),
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: FxColors.maroon)),
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Expanded(
                        child: Text('Comisión FarmaExpress (10 %)',
                            style: TextStyle(fontSize: 12.5, color: FxColors.grey))),
                    Text(soles(r.total * AppState.commissionRate),
                        style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
                  ]),
                ]),
              ),
              if (r.requiresRx) ...[
                const SectionTitle('Receta adjunta'),
                _prescription(r),
              ],
              if (pending) ...[
                const SectionTitle('Verificación del químico-farmacéutico'),
                Container(
                  decoration: cardDecoration(),
                  child: Column(children: [
                    for (var i = 0; i < _checks.length; i++)
                      CheckboxListTile(
                        value: _checks[i],
                        onChanged: (v) => setState(() => _checks[i] = v ?? false),
                        title: Text(_checkLabels[i],
                            style: const TextStyle(fontSize: 14)),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                      ),
                  ]),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _checks.every((c) => c)
                      ? () {
                          s.approve(r);
                          toast(context,
                              'Receta aprobada: el cliente ya puede recoger');
                        }
                      : null,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text('Aprobar receta y separar productos'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: FxColors.red),
                  onPressed: _reject,
                  icon: const Icon(Icons.report_gmailerrorred),
                  label: const Text('Observar receta'),
                ),
              ],
              if (ready) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => deliverByCode(context, r.pharmacy, expected: r),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Entregar pedido'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: FxColors.red),
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Cancelar pedido',
                        '¿El cliente no recogió o pidió cancelar ${r.code}?',
                        ok: 'Cancelar pedido', danger: true);
                    if (ok) s.cancelReservation(r);
                  },
                  child: const Text('Cancelar pedido'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _prescription(Reservation r) {
    final path = r.rxImagePath;
    if (path == null) return _mockPrescription(r);
    final file = File(path);
    final hasOcr = r.ocrId != null;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: () => showDialog<void>(
            context: context,
            builder: (c) => Dialog(
              insetPadding: const EdgeInsets.all(12),
              child: InteractiveViewer(
                  maxScale: 5, child: Image.file(file, fit: BoxFit.contain)),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(file,
                height: 260,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                    height: 80,
                    alignment: Alignment.center,
                    color: FxColors.light,
                    child: const Text('Imagen no disponible'))),
          ),
        ),
        const SizedBox(height: 4),
        const Text('Toca la imagen para ampliarla',
            style: TextStyle(fontSize: 11.5, color: FxColors.grey)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(hasOcr ? Icons.auto_awesome : Icons.info_outline,
              size: 16, color: FxColors.blue),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                hasOcr
                    ? 'Pre-validación automática (receta n.° ${r.ocrId}): foto nítida'
                        '${r.ocrSharpness == null ? '' : ' (${r.ocrSharpness!.toStringAsFixed(1)})'}, '
                        'firma y sello ${r.ocrDetector == 'yolo' ? 'detectados por YOLO' : 'en modo simulado'}, '
                        'lectura OCR${r.ocrConfidence == null ? '' : ' con ${r.ocrConfidence!.toStringAsFixed(0)} % de confianza'}.'
                    : 'Receta adjuntada sin lectura automática (servidor OCR no disponible).',
                style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
          ),
        ]),
        if (hasOcr) ...[
          const SizedBox(height: 6),
          Text(
              r.ocrMeds.isEmpty
                  ? 'Medicamentos leídos: ninguno identificado; verificar manualmente.'
                  : 'Medicamentos leídos: ${r.ocrMeds.join(', ')}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ]),
    );
  }

  Widget _mockPrescription(Reservation r) => Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE9DCCB)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('RECETA MÉDICA',
                  style: TextStyle(
                      letterSpacing: 2,
                      fontWeight: FontWeight.w800,
                      color: FxColors.dark)),
              const SizedBox(height: 6),
              Text('Paciente: ${r.patient}', style: const TextStyle(fontSize: 13)),
              Text('Fecha: ${ddmmyyyy(r.createdAt)}',
                  style: const TextStyle(fontSize: 13)),
              for (final i in r.items.where((i) => i.offer.medicine.requiresRx))
                Text('Rp.: ${i.offer.medicine.name} ${i.offer.medicine.presentation} · ${i.qty} u.',
                    style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('Firma y sello del médico',
                    style: TextStyle(
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                        color: FxColors.grey)),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          const Row(children: [
            Icon(Icons.auto_awesome, size: 16, color: FxColors.blue),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                  'Lectura OCR (simulada): paciente, medicamentos y fecha detectados correctamente.',
                  style: TextStyle(fontSize: 12.5, color: FxColors.grey)),
            ),
          ]),
        ]),
      );

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 100,
              child: Text(k, style: const TextStyle(color: FxColors.grey))),
          Expanded(
            child: Text(v,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: FxColors.dark)),
          ),
        ]),
      );
}
