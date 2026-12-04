import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'orders.dart';
import 'pharmacy_shell.dart';
import 'responsive.dart';

class DashboardScreen extends StatelessWidget {
  final Pharmacy p;
  const DashboardScreen(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final wide = isWide(context);
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final now = DateTime.now();
            final toValidate = s.byStatus(p, ReservationStatus.porValidar);
            final toDeliver = s.byStatus(p, ReservationStatus.lista);
            final salesToday = s.salesOn(p, now);
            final delToday = s.deliveriesOn(p, now);
            final salesMonth = s.salesThisMonth(p);
            final delMonth = s.deliveriesThisMonth(p);
            final fee = salesMonth * AppState.commissionRate;
            final series = s.salesSeries(p, 7);
            final week = series.fold(0.0, (a, e) => a + e.$2);

            final header = Row(children: [
              const FxLogo(size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(wide ? 'Panel de farmacia · ${p.name}' : 'Panel de farmacia',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
              ),
              Pill(p.premium ? 'Plan Premium' : 'Plan Básico',
                  color: p.premium ? FxColors.maroon : FxColors.grey,
                  icon: p.premium ? Icons.workspace_premium : null),
            ]);

            final hero = Container(
              padding: const EdgeInsets.all(18),
              decoration: heroDecoration(),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${ddmmyyyy(now)} · ${p.hoursLabel}',
                    style: const TextStyle(color: FxColors.pink)),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: FxColors.maroon,
                      minimumSize: const Size.fromHeight(46)),
                  onPressed: () => deliverByCode(context, p),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Entregar pedido con código QR'),
                ),
              ]),
            );

            final validateTile = _ActionTile(
              icon: Icons.document_scanner_outlined,
              color: FxColors.amber,
              value: '${toValidate.length}',
              label: 'Recetas por validar',
              onTap: () => PharmacyShell.openOrders(0),
            );
            final deliverTile = _ActionTile(
              icon: Icons.shopping_bag_outlined,
              color: FxColors.green,
              value: '${toDeliver.length}',
              label: 'Pedidos por entregar',
              onTap: () => PharmacyShell.openOrders(1),
            );

            final kpis = GridView.count(
              crossAxisCount: wide ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: wide ? 1.9 : 1.55,
              children: [
                _Kpi('Ventas de hoy', soles(salesToday),
                    '$delToday pedidos entregados', Icons.today),
                _Kpi('Ventas del mes', soles(salesMonth),
                    '$delMonth pedidos entregados', Icons.calendar_month),
                _Kpi('Comisión FarmaExpress', soles(fee),
                    '${(AppState.commissionRate * 100).round()} % de las ventas del mes',
                    Icons.percent),
                _Kpi('Calificación', s.ratingFor(p).toStringAsFixed(1),
                    '${s.reviewsCountFor(p)} reseñas', Icons.star_outline),
              ],
            );

            final sales = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionTitle('Ventas de los últimos 7 días',
                  trailing: Text(soles(week),
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: FxColors.maroon))),
              _SalesBars(series),
            ]);

            final top = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SectionTitle('Más reservados'),
              Container(
                decoration: cardDecoration(),
                child: Column(children: [
                  for (final (m, n) in s.topProducts(p))
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: FxColors.light,
                        child: Icon(m.icon, size: 18, color: FxColors.maroon),
                      ),
                      title: Text(m.name),
                      subtitle: Text(m.presentation),
                      trailing: Text('$n u.',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, color: FxColors.dark)),
                    ),
                ]),
              ),
            ]);

            final pendingCards = [for (final r in toValidate.take(wide ? 4 : 2)) OrderCard(r)];

            final children = wide
                ? <Widget>[
                    header,
                    const SizedBox(height: 18),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 5, child: hero),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 4,
                        child: Column(children: [
                          validateTile,
                          const SizedBox(height: 12),
                          deliverTile,
                        ]),
                      ),
                    ]),
                    if (pendingCards.isNotEmpty) ...[
                      const SectionTitle('Recetas esperando validación'),
                      Wrap(spacing: 12, children: [
                        for (final c in pendingCards)
                          SizedBox(width: 460, child: c),
                      ]),
                    ],
                    const SectionTitle('Resumen'),
                    kpis,
                    const SizedBox(height: 4),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 3, child: sales),
                      const SizedBox(width: 16),
                      Expanded(flex: 2, child: top),
                    ]),
                    const SectionTitle('Demanda que estás perdiendo'),
                    p.premium ? _LostDemand(p) : _PremiumTeaser(p),
                  ]
                : <Widget>[
                    header,
                    const SizedBox(height: 14),
                    hero,
                    const SectionTitle('Requieren tu atención'),
                    Row(children: [
                      Expanded(child: validateTile),
                      const SizedBox(width: 12),
                      Expanded(child: deliverTile),
                    ]),
                    if (pendingCards.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...pendingCards,
                    ],
                    const SectionTitle('Resumen'),
                    kpis,
                    sales,
                    top,
                    const SectionTitle('Demanda que estás perdiendo'),
                    p.premium ? _LostDemand(p) : _PremiumTeaser(p),
                  ];

            final list = ListView(
              padding: wide
                  ? const EdgeInsets.fromLTRB(32, 24, 32, 32)
                  : const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: children,
            );
            return wide ? DesktopCenter(maxWidth: 1240, child: list) : list;
          },
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final VoidCallback onTap;
  const _ActionTile(
      {required this.icon,
      required this.color,
      required this.value,
      required this.label,
      required this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: cardRadius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: cardDecoration(),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
                Text(label,
                    style: const TextStyle(fontSize: 12, color: FxColors.grey)),
              ]),
            ),
          ]),
        ),
      );
}

class _Kpi extends StatelessWidget {
  final String title;
  final String value;
  final String sub;
  final IconData icon;
  const _Kpi(this.title, this.value, this.sub, this.icon);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Icon(icon, size: 16, color: FxColors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(title,
                      overflow: TextOverflow.ellipsis,
                      style:
                          const TextStyle(fontSize: 12.5, color: FxColors.grey)),
                ),
              ]),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
              ),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11.5, color: FxColors.grey)),
            ]),
      );
}

class _SalesBars extends StatelessWidget {
  final List<(DateTime, double)> series;
  const _SalesBars(this.series);
  static const _days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  @override
  Widget build(BuildContext context) {
    final maxV = series.fold(1.0, (a, e) => e.$2 > a ? e.$2 : a);
    return Container(
      height: 190,
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
      decoration: cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < series.length; i++)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text(series[i].$2 == 0 ? '–' : series[i].$2.round().toString(),
                    style: const TextStyle(fontSize: 10.5, color: FxColors.grey)),
                const SizedBox(height: 4),
                Container(
                  height: 110 * (series[i].$2 / maxV) + 2,
                  margin: const EdgeInsets.symmetric(horizontal: 7),
                  decoration: BoxDecoration(
                    color: i == series.length - 1
                        ? FxColors.maroon
                        : FxColors.maroon.withValues(alpha: 0.35),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(6)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                    i == series.length - 1
                        ? 'Hoy'
                        : _days[series[i].$1.weekday - 1],
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: i == series.length - 1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: FxColors.dark)),
              ]),
            ),
        ],
      ),
    );
  }
}

class _LostDemand extends StatelessWidget {
  final Pharmacy p;
  const _LostDemand(this.p);
  @override
  Widget build(BuildContext context) {
    final list = AppState.instance.lostDemand(p);
    return Container(
      decoration: cardDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(
              'Productos que los usuarios reservaron en otras farmacias de la zona y que aquí están agotados o no se venden.',
              style: TextStyle(fontSize: 12.5, color: FxColors.grey)),
        ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Sin demanda perdida este mes.'),
          ),
        for (final (m, n) in list)
          ListTile(
            dense: true,
            leading: const Icon(Icons.trending_down, color: FxColors.red),
            title: Text(m.name),
            subtitle: Text(m.presentation),
            trailing: Text('$n u.',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextButton.icon(
            onPressed: () => PharmacyShell.tab.value = 2,
            icon: const Icon(Icons.inventory_2_outlined),
            label: const Text('Ver disponibilidad sincronizada'),
          ),
        ),
      ]),
    );
  }
}

class _PremiumTeaser extends StatelessWidget {
  final Pharmacy p;
  const _PremiumTeaser(this.p);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: cardDecoration(color: FxColors.light),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.lock_outline, color: FxColors.maroon),
            SizedBox(width: 8),
            Text('Reporte de demanda · Plan Premium',
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: FxColors.dark)),
          ]),
          const SizedBox(height: 6),
          const Text(
              'Descubre qué productos buscan los usuarios de tu zona y no encuentran en tu farmacia, para no perder ventas.',
              style: TextStyle(fontSize: 13, color: FxColors.dark)),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => PharmacyShell.tab.value = 3,
            child: Text(
                'Conocer el Plan Premium · ${soles(AppState.premiumFee)}/mes'),
          ),
        ]),
      );
}
