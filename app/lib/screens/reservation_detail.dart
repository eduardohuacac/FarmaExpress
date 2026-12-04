import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'cart.dart';
import 'pharmacy_detail.dart';
import 'status_ui.dart';

class ReservationDetailScreen extends StatelessWidget {
  final Reservation reservation;
  final bool justCreated;
  const ReservationDetailScreen(this.reservation,
      {super.key, this.justCreated = false});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final r = reservation;
        final ready = r.status == ReservationStatus.lista;
        final (statusText, statusColor, statusIcon) = statusInfo(r.status);
        final pending = r.status == ReservationStatus.porValidar;
        return Scaffold(
          appBar: AppBar(
              title: Text(justCreated ? 'Reserva confirmada' : 'Reserva ${r.code}')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (justCreated && !pending)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Row(children: [
                    Icon(Icons.check_circle, color: FxColors.green, size: 30),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text('¡Listo! Tus productos están separados',
                          style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: FxColors.dark)),
                    ),
                  ]),
                ),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: cardDecoration(),
                child: Column(children: [
                  if (pending)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Column(children: [
                        SizedBox(
                            width: 56,
                            height: 56,
                            child: CircularProgressIndicator(
                                strokeWidth: 3, color: FxColors.amber)),
                        SizedBox(height: 14),
                        Text('El químico-farmacéutico está revisando tu receta',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: FxColors.dark)),
                        SizedBox(height: 4),
                        Text('Tu código QR aparecerá aquí al aprobarse.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: FxColors.grey)),
                      ]),
                    )
                  else
                    Opacity(opacity: ready ? 1 : 0.3, child: FakeQr(r.code, size: 180)),
                  const SizedBox(height: 10),
                  Text(r.code,
                      style: const TextStyle(
                          fontSize: 26,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w800,
                          color: FxColors.maroon)),
                  if (!pending)
                    Text(
                        ready
                            ? 'Muestra este código en la farmacia'
                            : 'Este código ya no es válido',
                        style: const TextStyle(color: FxColors.grey)),
                  const SizedBox(height: 10),
                  Pill(statusText, color: statusColor, icon: statusIcon),
                  const Divider(height: 28, color: FxColors.light, thickness: 1.5),
                  _row('Farmacia', r.pharmacy.name),
                  _row('Dirección', r.pharmacy.address),
                  _row('Paciente', r.patient),
                  if (ready)
                    _row('Recoger',
                        '${relativeDay(r.pickupFrom)}, de ${hhmm(r.pickupFrom)} a ${hhmm(r.pickupBefore)}')
                  else
                    _row('Fecha', '${ddmmyyyy(r.createdAt)} · ${hhmm(r.createdAt)}'),
                  _row('Pago', s.paymentMethod),
                  if (r.requiresRx)
                    _row('Receta', switch (r.status) {
                      ReservationStatus.porValidar => 'En revisión',
                      ReservationStatus.rechazada => 'Observada: ${r.rejectReason ?? ''}',
                      _ => 'Validada por Q.F.',
                    }),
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
                        Text(soles(i.subtotal),
                            style: const TextStyle(color: FxColors.dark)),
                      ]),
                    ),
                  const Divider(height: 18),
                  Row(children: [
                    const Expanded(
                        child: Text('Total a pagar en farmacia',
                            style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: FxColors.dark))),
                    Text(soles(r.total),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: FxColors.maroon)),
                  ]),
                ]),
              ),
              if (pending) ...[
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(color: FxColors.cream),
                  child: const Row(children: [
                    Icon(Icons.info_outline, color: FxColors.dark),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          'Demo: entra como farmacia desde tu perfil para aprobar o rechazar esta receta.',
                          style: TextStyle(fontSize: 13, color: FxColors.dark)),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Cancelar reserva',
                        '¿Deseas cancelar ${r.code}?',
                        ok: 'Sí, cancelar', danger: true);
                    if (ok) s.cancelReservation(r);
                  },
                  style: TextButton.styleFrom(foregroundColor: FxColors.red),
                  child: const Text('Cancelar reserva'),
                ),
              ] else if (ready) ...[
                Container(
                  margin: const EdgeInsets.only(top: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: cardDecoration(color: FxColors.light),
                  child: const Row(children: [
                    Icon(Icons.notifications_active_outlined,
                        color: FxColors.maroon),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                          'Te avisaremos por WhatsApp 10 minutos antes de la hora límite de recojo.',
                          style: TextStyle(fontSize: 13, color: FxColors.dark)),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => toast(context,
                          'Rutas con mapas reales: disponible en la siguiente versión'),
                      icon: const Icon(Icons.directions),
                      label: const Text('Cómo llegar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          toast(context, 'Llamando a ${r.pharmacy.phone}…'),
                      icon: const Icon(Icons.call),
                      label: const Text('Llamar'),
                    ),
                  ),
                ]),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => _pickup(context, r),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Simular recojo en farmacia'),
                ),
                TextButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Cancelar reserva',
                        'Los productos se liberarán en ${r.pharmacy.name}. ¿Deseas cancelar ${r.code}?',
                        ok: 'Sí, cancelar', danger: true);
                    if (ok) s.cancelReservation(r);
                  },
                  style: TextButton.styleFrom(foregroundColor: FxColors.red),
                  child: const Text('Cancelar reserva'),
                ),
              ] else ...[
                if (r.status == ReservationStatus.recogida) ...[
                  const SectionTitle('Tu calificación'),
                  if (r.rating != null)
                    Row(children: [
                      Stars(r.rating!.toDouble(), size: 26),
                      const SizedBox(width: 8),
                      Text('${r.rating}/5',
                          style: const TextStyle(color: FxColors.dark)),
                    ])
                  else
                    OutlinedButton.icon(
                      onPressed: () => _rate(context, r),
                      icon: const Icon(Icons.star_outline_rounded),
                      label: const Text('Calificar farmacia'),
                    ),
                ],
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    final n = s.reorder(r);
                    if (n == 0) {
                      toast(context, 'Estos productos no están disponibles ahora');
                    } else {
                      go(context, const CartScreen());
                    }
                  },
                  icon: const Icon(Icons.replay),
                  label: const Text('Volver a reservar'),
                ),
              ],
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => go(context, PharmacyDetailScreen(r.pharmacy)),
                child: const Text('Ver farmacia'),
              ),
              const Disclaimer(),
            ],
          ),
        );
      },
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 92,
              child: Text(k, style: const TextStyle(color: FxColors.grey))),
          Expanded(
            child: Text(v,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, color: FxColors.dark)),
          ),
        ]),
      );

  Future<void> _pickup(BuildContext context, Reservation r) async {
    AppState.instance.markPicked(r);
    await _rate(context, r, title: '¡Productos entregados!');
  }

  Future<void> _rate(BuildContext context, Reservation r,
      {String title = 'Califica tu experiencia'}) async {
    var stars = 5;
    final comment = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('¿Cómo te atendieron en ${r.pharmacy.name}?'),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setD(() => stars = i),
                    icon: Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: FxColors.amber,
                        size: 32),
                  ),
              ]),
              TextField(
                controller: comment,
                maxLines: 3,
                decoration: fieldDecoration('Comentario (opcional)'),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Ahora no')),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Enviar'),
            ),
          ],
        ),
      ),
    );
    if (sent == true) {
      AppState.instance.rate(r, stars, comment.text);
      if (context.mounted) {
        toast(context, '¡Gracias! Tu reseña ayuda a otros usuarios.');
      }
    }
    comment.dispose();
  }
}
