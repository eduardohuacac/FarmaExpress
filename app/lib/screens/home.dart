import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'cart.dart';
import 'notifications.dart';
import 'pharmacies.dart';
import 'reservation_detail.dart';
import 'search.dart';
import '../main.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: s,
          builder: (context, _) {
            final nearby = [...pharmacies]
              ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
            final favs = nearby.where(s.isFavorite).toList();
            final active = s.activeReservations;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                Row(children: [
                  const FxLogo(size: 38),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('FarmaExpress',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: FxColors.maroon)),
                  ),
                  IconButton(
                    tooltip: 'Carrito',
                    onPressed: () => go(context, const CartScreen()),
                    icon: Badge(
                      isLabelVisible: s.cartCount > 0,
                      label: Text('${s.cartCount}'),
                      child: const Icon(Icons.shopping_bag_outlined,
                          color: FxColors.dark),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Notificaciones',
                    onPressed: () => go(context, const NotificationsScreen()),
                    icon: Badge(
                      isLabelVisible: s.unreadCount > 0,
                      label: Text('${s.unreadCount}'),
                      child: const Icon(Icons.notifications_none,
                          color: FxColors.dark),
                    ),
                  ),
                ]),
                const SizedBox(height: 16),
                Text('Hola, ${s.profile?.firstName ?? ''} 👋',
                    style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: FxColors.dark)),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.place_outlined,
                      size: 16, color: FxColors.grey),
                  Text(' ${s.profile?.district ?? 'Wanchaq'}, Cusco',
                      style: const TextStyle(color: FxColors.grey)),
                ]),
                const SizedBox(height: 14),
                InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => go(context, const SearchScreen()),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 15),
                    decoration: cardDecoration().copyWith(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: FxColors.light, width: 2)),
                    child: const Row(children: [
                      Icon(Icons.search, color: FxColors.maroon),
                      SizedBox(width: 12),
                      Text('Buscar medicamento, síntoma o farmacia',
                          style: TextStyle(color: FxColors.grey, fontSize: 15)),
                    ]),
                  ),
                ),
                const SizedBox(height: 12),
                PressScale(
                  child: GestureDetector(
                    onTap: () => RootShell.tab.value = 1,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                      decoration: BoxDecoration(
                        gradient: FxColors.gradient,
                        borderRadius: cardRadius,
                        boxShadow: [
                          BoxShadow(
                              color: FxColors.maroon.withValues(alpha: 0.30),
                              blurRadius: 18,
                              offset: const Offset(0, 8)),
                        ],
                      ),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.auto_awesome,
                                            size: 14, color: Colors.white),
                                        SizedBox(width: 5),
                                        Text('FarmIA',
                                            style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white)),
                                      ]),
                                ),
                                const SizedBox(height: 10),
                                const Text('¿No sabes qué comprar?',
                                    style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('Cuéntale tu malestar',
                                            style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: FxColors.deep)),
                                        SizedBox(width: 6),
                                        Icon(Icons.chevron_right,
                                            size: 18, color: FxColors.deep),
                                      ]),
                                ),
                              ]),
                        ),
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.medication_rounded,
                              size: 44, color: Colors.white),
                        ),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 112,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final e in categoryIcons.entries)
                        _CategoryTile(e.key, e.value),
                    ],
                  ),
                ),
                for (final r in active.take(2)) _ActiveReservationCard(r),
                if (favs.isNotEmpty) ...[
                  const SectionTitle('Tus farmacias favoritas'),
                  SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: favs.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) => _FavChip(favs[i]),
                    ),
                  ),
                ],
                SectionTitle(
                  'Farmacias cercanas',
                  trailing: TextButton(
                    onPressed: () => go(context, const PharmaciesScreen()),
                    child: const Text('Ver mapa y todas'),
                  ),
                ),
                for (final p in nearby.take(5)) PharmacyCard(p),
                const Disclaimer(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final String name;
  final IconData icon;
  const _CategoryTile(this.name, this.icon);
  @override
  Widget build(BuildContext context) => PressScale(
        child: GestureDetector(
          onTap: () => go(context, SearchScreen(initialCategory: name)),
          child: Container(
            width: 88,
            margin: const EdgeInsets.only(right: 10, bottom: 4),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: cardDecoration(),
            child: Column(children: [
              IconTile(icon, size: 42),
              const SizedBox(height: 6),
              Text(name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: FxColors.dark)),
            ]),
          ),
        ),
      );
}

class _FavChip extends StatelessWidget {
  final Pharmacy p;
  const _FavChip(this.p);
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: cardRadius,
        onTap: () => go(context, PharmaciesScreen.detail(p)),
        child: Container(
          width: 200,
          padding: const EdgeInsets.all(12),
          decoration: cardDecoration(color: FxColors.light),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.favorite, size: 16, color: FxColors.maroon),
              const SizedBox(width: 6),
              Expanded(
                child: Text(p.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: FxColors.dark)),
              ),
            ]),
            const SizedBox(height: 6),
            Text('${p.distanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
            const SizedBox(height: 4),
            OpenStatusText(p),
          ]),
        ),
      );
}

class _ActiveReservationCard extends StatelessWidget {
  final Reservation r;
  const _ActiveReservationCard(this.r);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: InkWell(
          borderRadius: cardRadius,
          onTap: () => go(context, ReservationDetailScreen(r)),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: heroDecoration(),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12)),
                child: r.status == ReservationStatus.porValidar ? const SizedBox(width: 52, height: 52, child: Icon(Icons.hourglass_top, color: FxColors.maroon, size: 30)) : FakeQr(r.code, size: 52),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.status == ReservationStatus.porValidar ? 'Receta en validación' : 'Reserva lista para recoger',
                          style: TextStyle(
                              color: FxColors.pink,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                      Text('${r.code} · ${r.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700)),
                      Text(
                          r.status == ReservationStatus.porValidar ? '${r.pharmacy.name} · esperando al químico-farmacéutico' : '${r.pharmacy.name} · ${relativeDay(r.pickupFrom)} hasta ${hhmm(r.pickupBefore)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: FxColors.light, fontSize: 12.5)),
                    ]),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ]),
          ),
        ),
      );
}
