import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import '../main.dart';
import 'reservation_detail.dart';
import 'status_ui.dart';

class ReservationsScreen extends StatelessWidget {
  const ReservationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis reservas'),
          bottom: const TabBar(
            labelColor: FxColors.maroon,
            indicatorColor: FxColors.maroon,
            tabs: [Tab(text: 'Activas'), Tab(text: 'Historial')],
          ),
        ),
        body: ListenableBuilder(
          listenable: s,
          builder: (context, _) => TabBarView(children: [
            _list(context, s.activeReservations,
                empty: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'No tienes reservas activas',
                  subtitle: 'Busca un medicamento y resérvalo en segundos.',
                  action: FilledButton(
                    onPressed: () => RootShell.tab.value = 0,
                    child: const Text('Ir a inicio'),
                  ),
                )),
            _list(context, s.pastReservations,
                empty: const EmptyState(
                    icon: Icons.history,
                    title: 'Aún no hay historial',
                    subtitle: 'Aquí verás tus reservas entregadas, canceladas u observadas.')),
          ]),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Reservation> list,
          {required Widget empty}) =>
      list.isEmpty
          ? ListView(children: [empty])
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [for (final r in list) _ReservationTile(r)],
            );
}

class _ReservationTile extends StatelessWidget {
  final Reservation r;
  const _ReservationTile(this.r);
  @override
  Widget build(BuildContext context) {
    final ready = r.status == ReservationStatus.lista;
    final (label, color, icon) = statusInfo(r.status);
    final pill = ready
        ? Pill(
            'Recoger ${relativeDay(r.pickupFrom).toLowerCase()} hasta ${hhmm(r.pickupBefore)}',
            color: FxColors.green,
            icon: Icons.storefront)
        : Pill(label, color: color, icon: icon);
    return InkWell(
      borderRadius: cardRadius,
      onTap: () => go(context, ReservationDetailScreen(r)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: cardDecoration(),
        child: Row(children: [
          Container(
            width: 56,
            height: 56,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: FxColors.light, borderRadius: BorderRadius.circular(12)),
            child: r.status == ReservationStatus.porValidar
                ? const Icon(Icons.hourglass_top, color: FxColors.amber)
                : Opacity(
                    opacity: ready ? 1 : 0.35, child: FakeQr(r.code, size: 44)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${r.code} · ${r.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: FxColors.dark)),
              Text('${r.pharmacy.name} · ${ddmm(r.createdAt)} · ${soles(r.total)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
              const SizedBox(height: 6),
              pill,
            ]),
          ),
          const Icon(Icons.chevron_right, color: FxColors.grey),
        ]),
      ),
    );
  }
}
