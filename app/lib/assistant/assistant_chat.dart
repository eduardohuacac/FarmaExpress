import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import '../screens/product_detail.dart';
import 'assistant_service.dart';

class _Msg {
  final bool fromUser;
  final String? text;
  final FarmiaReply? reply;
  final bool isError;
  const _Msg.user(this.text)
      : fromUser = true,
        reply = null,
        isError = false;
  const _Msg.bot(this.reply)
      : fromUser = false,
        text = null,
        isError = false;
  const _Msg.error(this.text)
      : fromUser = false,
        reply = null,
        isError = true;
}

/// Chat con el agente FarmIA (n8n).
class AssistantChatScreen extends StatefulWidget {
  final String patientLabel;
  final String? age;
  final String? allergies;
  final String? initialMessage;
  const AssistantChatScreen({
    super.key,
    required this.patientLabel,
    this.age,
    this.allergies,
    this.initialMessage,
  });
  @override
  State<AssistantChatScreen> createState() => _AssistantChatScreenState();
}

class _AssistantChatScreenState extends State<AssistantChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[];
  late final String _sessionId =
      'app-${DateTime.now().millisecondsSinceEpoch}';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final first = widget.initialMessage;
    if (first != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(first));
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _busy) return;
    _ctrl.clear();
    setState(() {
      _msgs.add(_Msg.user(t));
      _busy = true;
    });
    _toBottom();
    try {
      final r = await FarmiaService.ask(
          message: t,
          sessionId: _sessionId,
          age: widget.age,
          allergies: widget.allergies);
      if (!mounted) return;
      setState(() => _msgs.add(_Msg.bot(r)));
    } on FarmiaException catch (e) {
      if (!mounted) return;
      setState(() => _msgs.add(_Msg.error(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
      _toBottom();
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          const CircleAvatar(
            radius: 17,
            backgroundColor: FxColors.maroon,
            child: Icon(Icons.auto_awesome, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('FarmIA',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('Consulta: ${widget.patientLabel}',
                style: const TextStyle(fontSize: 12, color: FxColors.grey)),
          ]),
        ]),
        actions: [
          IconButton(
            tooltip: 'Nueva conversación',
            onPressed: _busy
                ? null
                : () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                    builder: (_) => AssistantChatScreen(
                        patientLabel: widget.patientLabel,
                        age: widget.age,
                        allergies: widget.allergies))),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(children: [
        Container(
          width: double.infinity,
          color: FxColors.cream,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: const Text(
              'Solo orienta sobre productos de venta libre. Ante síntomas graves acude a un establecimiento de salud o llama al 106.',
              style: TextStyle(fontSize: 12, color: FxColors.dark)),
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            children: [
              const _BotBubble(
                  child: Text(
                      'Hola, soy FarmIA. Cuéntame qué malestar tienes, desde cuándo y si hay fiebre u otro síntoma. Te sugeriré productos de venta libre o te diré a qué especialista acudir.',
                      style: TextStyle(height: 1.4))),
              for (final m in _msgs)
                if (m.fromUser)
                  _UserBubble(m.text!)
                else if (m.isError)
                  _BotBubble(
                      error: true,
                      child: Text(m.text!,
                          style: const TextStyle(color: FxColors.red)))
                else
                  _ReplyView(m.reply!),
              if (_busy) const _Typing(),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: FxColors.line))),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _send,
                  decoration: InputDecoration(
                    hintText: 'Describe el malestar…',
                    filled: true,
                    fillColor: FxColors.bg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: FxColors.maroon),
                onPressed: _busy ? null : () => _send(_ctrl.text),
                icon: const Icon(Icons.send, color: Colors.white),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _UserBubble extends StatelessWidget {
  final String text;
  const _UserBubble(this.text);
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            gradient: FxColors.gradient,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(4)),
          ),
          child: Text(text, style: const TextStyle(color: Colors.white)),
        ),
      );
}

class _BotBubble extends StatelessWidget {
  final Widget child;
  final bool error;
  const _BotBubble({required this.child, this.error = false});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, right: 32),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: error ? FxColors.red : FxColors.line),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16)),
          ),
          child: child,
        ),
      );
}

class _Typing extends StatelessWidget {
  const _Typing();
  @override
  Widget build(BuildContext context) => const _BotBubble(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 10),
          Text('FarmIA está analizando…',
              style: TextStyle(color: FxColors.grey)),
        ]),
      );
}

class _ReplyView extends StatelessWidget {
  final FarmiaReply r;
  const _ReplyView(this.r);

  @override
  Widget build(BuildContext context) {
    // Solo se muestran productos que existen en el catálogo y son de venta libre.
    final meds = <(Medicine, String)>[
      for (final p in r.products)
        for (final m in medicines.where((m) => m.id == p.id && !m.requiresRx))
          (m, p.reason),
    ];
    final derive = r.type == 'derivar';
    return _BotBubble(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (derive)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: (r.isEmergency ? FxColors.red : FxColors.amber)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(r.isEmergency ? Icons.emergency : Icons.local_hospital,
                  size: 16,
                  color: r.isEmergency ? FxColors.red : FxColors.amber),
              const SizedBox(width: 6),
              Text(r.isEmergency ? 'Atención urgente' : 'Requiere evaluación',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: r.isEmergency ? FxColors.red : FxColors.amber)),
            ]),
          ),
        Text(r.message, style: const TextStyle(height: 1.4)),
        if (meds.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text('Productos de venta libre sugeridos',
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: FxColors.maroon)),
          const SizedBox(height: 6),
          for (final (m, reason) in meds)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: FxColors.bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: FxColors.line)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(m.presentation,
                        style: const TextStyle(
                            fontSize: 12, color: FxColors.grey)),
                    if (reason.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(reason, style: const TextStyle(fontSize: 13)),
                    ],
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => go(context, ProductDetailScreen(m)),
                        icon: const Icon(Icons.storefront_outlined, size: 18),
                        label: const Text('Ver dónde comprar'),
                      ),
                    ),
                  ]),
            ),
        ],
        if (r.cautions.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Precauciones',
              style: TextStyle(fontWeight: FontWeight.w700)),
          for (final c in r.cautions)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('•  '),
                Expanded(child: Text(c, style: const TextStyle(fontSize: 13))),
              ]),
            ),
        ],
        if (r.specialist != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.person_search_outlined,
                size: 18, color: FxColors.blue),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                  '${derive ? 'Acude a' : 'Si no mejora, consulta con'}: ${r.specialist}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, color: FxColors.blue)),
            ),
          ]),
        ],
        const SizedBox(height: 10),
        Text(r.notice,
            style: const TextStyle(
                fontSize: 11, fontStyle: FontStyle.italic, color: FxColors.grey)),
      ]),
    );
  }
}
