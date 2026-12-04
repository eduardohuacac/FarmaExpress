import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';

class StoreScreen extends StatelessWidget {
  final Pharmacy p;
  const StoreScreen(this.p, {super.key});

  static final _hours = [for (var h = 0; h <= 24; h++) hh(h)];

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi farmacia')),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardDecoration(),
              child: Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                      color: FxColors.light,
                      borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.storefront, color: FxColors.maroon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Flexible(
                            child: Text(p.name,
                                style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: FxColors.dark)),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              size: 18, color: FxColors.maroon),
                        ]),
                        Text(p.address,
                            style: const TextStyle(
                                fontSize: 12.5, color: FxColors.grey)),
                        Text('Tel. ${p.phone}',
                            style: const TextStyle(
                                fontSize: 12.5, color: FxColors.grey)),
                      ]),
                ),
              ]),
            ),
            const SectionTitle('Horario y atención'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: cardDecoration(),
              child: Column(children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.is24h,
                  title: const Text('Atención 24 horas'),
                  onChanged: (v) => s.update(() {
                    if (v) {
                      p.openHour = 0;
                      p.closeHour = 24;
                    } else {
                      p.openHour = 8;
                      p.closeHour = 22;
                    }
                  }),
                ),
                if (!p.is24h) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(
                      child: PickerField(
                        label: 'Abre',
                        value: hh(p.openHour),
                        options: _hours.sublist(0, 24),
                        onChanged: (v) => s.update(
                            () => p.openHour = int.parse(v.substring(0, 2))),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PickerField(
                        label: 'Cierra',
                        value: hh(p.closeHour),
                        options: _hours.sublist(1),
                        onChanged: (v) => s.update(
                            () => p.closeHour = int.parse(v.substring(0, 2))),
                      ),
                    ),
                  ]),
                ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: p.qfOnDuty,
                  title: const Text('Químico-farmacéutico de guardia'),
                  subtitle: const Text('Se muestra a los usuarios en tu perfil'),
                  onChanged: (v) => s.update(() => p.qfOnDuty = v),
                ),
              ]),
            ),
            const SectionTitle('Plan FarmaExpress'),
            _PlanCard(p),
            const SectionTitle('Reseñas recientes'),
            for (final r in s.reviewsFor(p).take(3))
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: cardDecoration(),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Expanded(
                          child: Text(r.author,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: FxColors.dark)),
                        ),
                        Stars(r.stars.toDouble()),
                      ]),
                      const SizedBox(height: 4),
                      Text(r.text),
                    ]),
              ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: FxColors.red),
              onPressed: () async {
                final ok = await confirmDialog(context, 'Salir del panel',
                    '¿Deseas cerrar la sesión de ${p.name}?',
                    ok: 'Salir', danger: true);
                if (ok) s.logoutPharmacy();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión de farmacia'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final Pharmacy p;
  const _PlanCard(this.p);
  static const _benefits = [
    'Posición destacada en los resultados de tu zona',
    'Reporte mensual de demanda perdida',
    'Etiqueta «Farmacia recomendada»',
    'Atención prioritaria de soporte',
  ];
  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(color: p.premium ? FxColors.light : Colors.white),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(p.premium ? Icons.workspace_premium : Icons.storefront_outlined,
              color: FxColors.maroon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(p.premium ? 'Plan Premium activo' : 'Plan Básico (gratuito)',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.dark)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
            p.premium
                ? 'Pagas ${soles(AppState.premiumFee)} al mes además de la comisión por venta.'
                : 'Sin cuota fija: solo pagas una comisión de ${(AppState.commissionRate * 100).round()} % por cada venta concretada.',
            style: const TextStyle(fontSize: 13, color: FxColors.dark)),
        const SizedBox(height: 10),
        for (final b in _benefits)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              Icon(p.premium ? Icons.check_circle : Icons.add_circle_outline,
                  size: 16, color: p.premium ? FxColors.green : FxColors.grey),
              const SizedBox(width: 6),
              Expanded(child: Text(b, style: const TextStyle(fontSize: 13))),
            ]),
          ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: p.premium
              ? OutlinedButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Volver al Plan Básico',
                        'Perderás los beneficios Premium al terminar el mes.',
                        ok: 'Cambiar', danger: true);
                    if (ok) s.update(() => p.premium = false);
                  },
                  child: const Text('Volver al Plan Básico'),
                )
              : FilledButton(
                  onPressed: () async {
                    final ok = await confirmDialog(context, 'Activar Plan Premium',
                        '${soles(AppState.premiumFee)} al mes, sin permanencia. Puedes cancelarlo cuando quieras.',
                        ok: 'Activar');
                    if (ok) {
                      s.update(() => p.premium = true);
                      if (context.mounted) toast(context, 'Plan Premium activado');
                    }
                  },
                  child: Text('Activar Premium · ${soles(AppState.premiumFee)}/mes'),
                ),
        ),
      ]),
    );
  }
}
