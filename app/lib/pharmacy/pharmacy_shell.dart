import 'package:material_ui/material_ui.dart';
import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'dashboard.dart';
import 'orders.dart';
import 'inventory.dart';
import 'store.dart';
import 'responsive.dart';

class PharmacyShell extends StatefulWidget {
  const PharmacyShell({super.key});
  static final tab = ValueNotifier<int>(0);
  static final ordersTab = ValueNotifier<int>(0);
  static void openOrders(int sub) {
    ordersTab.value = sub;
    tab.value = 1;
  }

  @override
  State<PharmacyShell> createState() => _PharmacyShellState();
}

class _PharmacyShellState extends State<PharmacyShell> {
  @override
  void initState() {
    super.initState();
    PharmacyShell.tab.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    final p = s.staffPharmacy!;
    return ValueListenableBuilder<int>(
      valueListenable: PharmacyShell.tab,
      builder: (context, index, _) {
        final wide = isWide(context);
        final pages = IndexedStack(index: index, children: [
          DashboardScreen(p),
          OrdersScreen(p),
          wide ? DesktopCenter(child: InventoryScreen(p)) : InventoryScreen(p),
          wide ? DesktopCenter(child: StoreScreen(p)) : StoreScreen(p),
        ]);
        if (wide) {
          return Scaffold(
            body: Row(children: [
              ListenableBuilder(
                listenable: s,
                builder: (context, _) {
                  final pending = s.byStatus(p, ReservationStatus.porValidar).length;
                  return Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                            color: FxColors.deep.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(4, 0)),
                      ],
                    ),
                    child: NavigationRail(
                      extended: MediaQuery.sizeOf(context).width >= 1150,
                      minExtendedWidth: 220,
                      backgroundColor: Colors.white,
                      selectedIndex: index,
                      onDestinationSelected: (i) => PharmacyShell.tab.value = i,
                      indicatorColor: FxColors.light,
                      selectedIconTheme: const IconThemeData(color: FxColors.maroon),
                      unselectedIconTheme: const IconThemeData(color: FxColors.grey),
                      selectedLabelTextStyle: const TextStyle(
                          color: FxColors.maroon, fontWeight: FontWeight.w700),
                      unselectedLabelTextStyle: const TextStyle(
                          color: FxColors.grey, fontWeight: FontWeight.w600),
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Column(children: [
                          const FxLogo(size: 42),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: MediaQuery.sizeOf(context).width >= 1150 ? 180 : 64,
                            child: Text(p.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: FxColors.dark)),
                          ),
                        ]),
                      ),
                      labelType: MediaQuery.sizeOf(context).width >= 1150
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      destinations: [
                        const NavigationRailDestination(
                            icon: Icon(Icons.space_dashboard_outlined),
                            selectedIcon: Icon(Icons.space_dashboard),
                            label: Text('Panel')),
                        NavigationRailDestination(
                            icon: Badge(
                              isLabelVisible: pending > 0,
                              label: Text('$pending'),
                              backgroundColor: FxColors.amber,
                              child: const Icon(Icons.receipt_long_outlined),
                            ),
                            selectedIcon: const Icon(Icons.receipt_long),
                            label: const Text('Reservas')),
                        const NavigationRailDestination(
                            icon: Icon(Icons.inventory_2_outlined),
                            selectedIcon: Icon(Icons.inventory_2),
                            label: Text('Inventario')),
                        const NavigationRailDestination(
                            icon: Icon(Icons.storefront_outlined),
                            selectedIcon: Icon(Icons.storefront),
                            label: Text('Mi farmacia')),
                      ],
                    ),
                  );
                },
              ),
              Expanded(child: pages),
            ]),
          );
        }
        return Scaffold(
          body: pages,
          bottomNavigationBar: ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final pending = s.byStatus(p, ReservationStatus.porValidar).length;
              return NavigationBar(
                selectedIndex: index,
                onDestinationSelected: (i) => PharmacyShell.tab.value = i,
                destinations: [
                  const NavigationDestination(
                      icon: Icon(Icons.space_dashboard_outlined),
                      selectedIcon: Icon(Icons.space_dashboard),
                      label: 'Panel'),
                  NavigationDestination(
                      icon: Badge(
                        isLabelVisible: pending > 0,
                        label: Text('$pending'),
                        backgroundColor: FxColors.amber,
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: const Icon(Icons.receipt_long),
                      label: 'Reservas'),
                  const NavigationDestination(
                      icon: Icon(Icons.inventory_2_outlined),
                      selectedIcon: Icon(Icons.inventory_2),
                      label: 'Inventario'),
                  const NavigationDestination(
                      icon: Icon(Icons.storefront_outlined),
                      selectedIcon: Icon(Icons.storefront),
                      label: 'Mi farmacia'),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
