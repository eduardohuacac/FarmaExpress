import 'package:material_ui/material_ui.dart';
import 'state.dart';
import 'theme.dart';
import 'screens/auth.dart';
import 'screens/home.dart';
import 'screens/reservations.dart';
import 'screens/profile.dart';
import 'pharmacy/pharmacy_shell.dart';
import 'assistant/assistance_screen.dart';

void main() => runApp(const FarmaExpressApp());

class FarmaExpressApp extends StatelessWidget {
  const FarmaExpressApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'FarmaExpress',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: ListenableBuilder(
          listenable: AppState.instance,
          builder: (context, _) => AppState.instance.staffPharmacy != null
              ? const PharmacyShell()
              : AppState.instance.loggedIn
                  ? const RootShell()
                  : const WelcomeScreen(),
        ),
      );
}

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  static final tab = ValueNotifier<int>(0);
  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  @override
  void initState() {
    super.initState();
    RootShell.tab.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: RootShell.tab,
      builder: (context, index, _) => Scaffold(
        body: IndexedStack(
          index: index,
          children: const [
            HomeScreen(),
            AssistanceScreen(),
            ReservationsScreen(),
            ProfileScreen()
          ],
        ),
        bottomNavigationBar: ListenableBuilder(
          listenable: AppState.instance,
          builder: (context, _) => NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => RootShell.tab.value = i,
            destinations: [
              const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Inicio'),
              const NavigationDestination(
                  icon: Icon(Icons.auto_awesome_outlined),
                  selectedIcon: Icon(Icons.auto_awesome),
                  label: 'Asistencia'),
              NavigationDestination(
                  icon: Badge(
                    isLabelVisible:
                        AppState.instance.activeReservations.isNotEmpty,
                    label: Text(
                        '${AppState.instance.activeReservations.length}'),
                    child: const Icon(Icons.receipt_long_outlined),
                  ),
                  selectedIcon: const Icon(Icons.receipt_long),
                  label: 'Mis reservas'),
              const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Perfil'),
            ],
          ),
        ),
      ),
    );
  }
}
