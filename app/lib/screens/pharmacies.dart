import 'package:material_ui/material_ui.dart';

import '../data.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'pharmacy_detail.dart';
import '../nearby/nearby_map_screen.dart';
import '../nearby/location_preview_map.dart';

class PharmaciesScreen extends StatefulWidget {
  const PharmaciesScreen({super.key});
  static Widget detail(Pharmacy p) => PharmacyDetailScreen(p);
  @override
  State<PharmaciesScreen> createState() => _PharmaciesScreenState();
}

class _PharmaciesScreenState extends State<PharmaciesScreen> {
  bool _openNow = false;
  bool _h24 = false;
  bool _qf = false;
  bool _favs = false;
  bool _verifiedOnly = false;
  String _sort = 'Distancia';

  @override
  Widget build(BuildContext context) {
    final s = AppState.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmacias en tu zona'),
        actions: [
          IconButton(
            tooltip: 'Farmacias reales cerca de mí',
            onPressed: () => go(context, const NearbyMapScreen()),
            icon: const Icon(Icons.near_me_outlined),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final list =
              pharmacies.where((p) {
                if (_openNow && !p.isOpenNow) return false;
                if (_h24 && !p.is24h) return false;
                if (_qf && !p.qfOnDuty) return false;
                if (_favs && !s.isFavorite(p)) return false;
                if (_verifiedOnly && !p.verified) return false;
                return true;
              }).toList()..sort(
                (a, b) => _sort == 'Distancia'
                    ? a.distanceKm.compareTo(b.distanceKm)
                    : s.ratingFor(b).compareTo(s.ratingFor(a)),
              );
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              LocationPreviewMap(
                height: 190,
                onTap: () => go(context, const NearbyMapScreen()),
              ),
              const SizedBox(height: 6),
              const Text(
                'Tu ubicación actual. Las farmacias reales se buscan al tocar el botón.',
                style: TextStyle(fontSize: 11.5, color: FxColors.grey),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => go(context, const NearbyMapScreen()),
                icon: const Icon(Icons.near_me_outlined),
                label: const Text('Ver farmacias reales cerca de mí'),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _filter('Abiertas ahora', _openNow, (v) => _openNow = v),
                  _filter('24 horas', _h24, (v) => _h24 = v),
                  _filter('Q.F. de guardia', _qf, (v) => _qf = v),
                  _filter(
                    'Verificadas',
                    _verifiedOnly,
                    (v) => _verifiedOnly = v,
                  ),
                  _filter('Favoritas', _favs, (v) => _favs = v),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${list.length} farmacias',
                    style: const TextStyle(color: FxColors.grey),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _sort = _sort == 'Distancia'
                          ? 'Calificación'
                          : 'Distancia',
                    ),
                    icon: const Icon(Icons.sort, size: 18),
                    label: Text('Ordenar: $_sort'),
                  ),
                ],
              ),
              if (list.isEmpty)
                const EmptyState(
                  icon: Icons.storefront,
                  title: 'Ninguna farmacia coincide',
                  subtitle: 'Prueba quitando algún filtro.',
                ),
              for (final p in list) PharmacyCard(p),
            ],
          );
        },
      ),
    );
  }

  Widget _filter(String label, bool value, void Function(bool) set) =>
      FilterChip(
        label: Text(label),
        selected: value,
        onSelected: (v) => setState(() => set(v)),
        selectedColor: FxColors.light,
        checkmarkColor: FxColors.maroon,
        backgroundColor: Colors.white,
        side: const BorderSide(color: FxColors.light),
      );
}
