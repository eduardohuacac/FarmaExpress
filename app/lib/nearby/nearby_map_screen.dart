import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
import '../widgets.dart';
import 'osm_service.dart';

/// Mapa real (OpenStreetMap) con las farmacias que hay alrededor del usuario.
/// Solo muestra; no usa ni modifica la base de datos de FarmaExpress.
class NearbyMapScreen extends StatefulWidget {
  const NearbyMapScreen({super.key});
  @override
  State<NearbyMapScreen> createState() => _NearbyMapScreenState();
}

class _NearbyMapScreenState extends State<NearbyMapScreen> {
  static const _z = 16; // nivel de zoom de los mosaicos
  static const _grid = 5; // 5 x 5 mosaicos (~3 km de lado)
  static const _ts = 256.0;
  static const _radiusM = 1200;

  final _ctrl = TransformationController();
  UserLocation? _loc;
  List<OsmPharmacy> _list = const [];
  OsmPharmacy? _sel;
  bool _loading = true;
  String? _error;
  Size? _viewport;
  bool _centered = false;
  int _tx0 = 0, _ty0 = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  // ── Proyección Web Mercator ──
  static double _world() => _ts * (1 << _z);
  static double _wx(double lon) => (lon + 180) / 360 * _world();
  static double _wy(double lat) {
    final r = lat * math.pi / 180;
    return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * _world();
  }

  Offset _px(double lat, double lon) =>
      Offset(_wx(lon) - _tx0 * _ts, _wy(lat) - _ty0 * _ts);

  double get _metersPerPx {
    final lat = _loc?.lat ?? -13.5;
    return 156543.03392 * math.cos(lat * math.pi / 180) / (1 << _z);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _sel = null;
    });
    final loc = await OsmService.locate();
    if (!mounted) return;
    setState(() {
      _loc = loc;
      _tx0 = (_wx(loc.lon) / _ts).floor() - _grid ~/ 2;
      _ty0 = (_wy(loc.lat) / _ts).floor() - _grid ~/ 2;
      _centered = false;
    });
    try {
      final list = await OsmService.pharmaciesAround(loc, radiusM: _radiusM);
      if (!mounted) return;
      setState(() => _list = list);
    } on NearbyException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _centerOn(Offset p, {double? scale}) {
    final v = _viewport;
    if (v == null) return;
    final s = scale ?? _ctrl.value.getMaxScaleOnAxis();
    _ctrl.value = Matrix4.translationValues(
        v.width / 2 - p.dx * s, v.height / 2 - p.dy * s, 0)
      ..multiply(Matrix4.diagonal3Values(s, s, 1));
  }

  void _centerOnUser() {
    final l = _loc;
    if (l != null) _centerOn(_px(l.lat, l.lon));
  }

  void _select(OsmPharmacy p) {
    setState(() => _sel = p);
    _centerOn(_px(p.lat, p.lon));
  }

  Future<void> _open(Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) toast(context, 'No se pudo abrir Google Maps');
    } catch (_) {
      if (mounted) toast(context, 'No se pudo abrir Google Maps');
    }
  }

  Uri get _searchInGoogle {
    final l = _loc ?? OsmService.fallback;
    return Uri.parse('https://www.google.com/maps/search/farmacias/@${l.lat},${l.lon},16z');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Farmacias cerca de mí'),
        actions: [
          IconButton(
              tooltip: 'Actualizar',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(children: [
        Expanded(flex: 6, child: _mapArea()),
        Expanded(flex: 5, child: _listArea()),
      ]),
    );
  }

  Widget _mapArea() {
    final loc = _loc;
    if (loc == null) {
      return Container(
        color: FxColors.light,
        alignment: Alignment.center,
        child: const Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: FxColors.maroon),
          SizedBox(height: 12),
          Text('Obteniendo tu ubicación…'),
        ]),
      );
    }
    final me = _px(loc.lat, loc.lon);
    final radiusPx = _radiusM / _metersPerPx;
    const side = _grid * _ts;
    return LayoutBuilder(builder: (context, c) {
      _viewport = c.biggest;
      if (!_centered) {
        _centered = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _centerOn(me, scale: 1));
      }
      return Stack(children: [
        Positioned.fill(
          child: ClipRect(
            child: InteractiveViewer(
              transformationController: _ctrl,
              constrained: false,
              minScale: 0.5,
              maxScale: 4,
              boundaryMargin: const EdgeInsets.all(300),
              child: SizedBox(
                width: side,
                height: side,
                child: Stack(clipBehavior: Clip.none, children: [
                  for (var i = 0; i < _grid; i++)
                    for (var j = 0; j < _grid; j++)
                      Positioned(
                        left: i * _ts,
                        top: j * _ts,
                        width: _ts,
                        height: _ts,
                        child: Image.network(
                          'https://tile.openstreetmap.org/$_z/${_tx0 + i}/${_ty0 + j}.png',
                          headers: const {'User-Agent': OsmService.userAgent},
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) =>
                              Container(color: FxColors.light),
                        ),
                      ),
                  // Radio de búsqueda
                  Positioned(
                    left: me.dx - radiusPx,
                    top: me.dy - radiusPx,
                    width: radiusPx * 2,
                    height: radiusPx * 2,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: FxColors.blue.withValues(alpha: 0.06),
                          border: Border.all(
                              color: FxColors.blue.withValues(alpha: 0.4), width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  // Farmacias
                  for (final p in _list)
                    _marker(p, _px(p.lat, p.lon)),
                  // Usuario
                  Positioned(
                    left: me.dx - 11,
                    top: me.dy - 11,
                    child: IgnorePointer(
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: FxColors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                                color: FxColors.blue.withValues(alpha: 0.35),
                                blurRadius: 10,
                                spreadRadius: 4)
                          ],
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        if (loc.approximate && loc.note != null)
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                  color: FxColors.cream, borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.location_off_outlined, size: 18, color: FxColors.amber),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(loc.note!,
                        style: const TextStyle(fontSize: 12.5, color: FxColors.dark))),
              ]),
            ),
          ),
        Positioned(
          right: 10,
          bottom: _sel == null ? 26 : 150,
          child: FloatingActionButton.small(
            heroTag: 'recenter',
            backgroundColor: Colors.white,
            foregroundColor: FxColors.blue,
            onPressed: _centerOnUser,
            child: const Icon(Icons.my_location),
          ),
        ),
        Positioned(
          left: 6,
          bottom: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: Colors.white.withValues(alpha: 0.85),
            child: const Text('© OpenStreetMap contributors',
                style: TextStyle(fontSize: 10, color: FxColors.dark)),
          ),
        ),
        if (_sel != null)
          Positioned(left: 10, right: 10, bottom: 22, child: _selectedCard(_sel!)),
      ]);
    });
  }

  Widget _marker(OsmPharmacy p, Offset at) {
    final selected = identical(p, _sel);
    final size = selected ? 38.0 : 30.0;
    return Positioned(
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      child: GestureDetector(
        onTap: () => _select(p),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: selected ? FxColors.deep : FxColors.maroon,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: const [
              BoxShadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 2))
            ],
          ),
          child: Icon(Icons.local_pharmacy, color: Colors.white, size: size * 0.55),
        ),
      ),
    );
  }

  Widget _selectedCard(OsmPharmacy p) => Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(14),
        color: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 6, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: FxColors.dark)),
              ),
              Text(p.distanceLabel,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: FxColors.maroon)),
              IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _sel = null),
                  icon: const Icon(Icons.close, size: 18)),
            ]),
            Text(
                [
                  if (p.address != null) p.address!,
                  p.hours ?? 'Horario no registrado',
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: FxColors.grey)),
            const SizedBox(height: 6),
            Row(children: [
              FilledButton.icon(
                onPressed: () => _open(p.directionsUri),
                icon: const Icon(Icons.directions_walk, size: 18),
                label: const Text('Cómo llegar'),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _open(p.googleMapsUri),
                icon: const Icon(Icons.map_outlined, size: 18),
                label: const Text('Google Maps'),
              ),
            ]),
          ]),
        ),
      );

  Widget _listArea() {
    if (_loading) {
      return const Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(color: FxColors.maroon),
          SizedBox(height: 12),
          Text('Buscando farmacias en OpenStreetMap…'),
        ]),
      );
    }
    if (_error != null) {
      return ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.cloud_off, size: 40, color: FxColors.red),
        const SizedBox(height: 8),
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 12),
        FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar')),
        TextButton.icon(
            onPressed: () => _open(_searchInGoogle),
            icon: const Icon(Icons.map_outlined),
            label: const Text('Buscar farmacias en Google Maps')),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      children: [
        Row(children: [
          Expanded(
            child: Text(
                _list.isEmpty
                    ? 'No hay farmacias registradas a ${_radiusM ~/ 100 / 10} km'
                    : '${_list.length} farmacias a menos de ${_radiusM ~/ 100 / 10} km',
                style: const TextStyle(
                    fontWeight: FontWeight.w800, color: FxColors.dark)),
          ),
          TextButton.icon(
              onPressed: () => _open(_searchInGoogle),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Google Maps')),
        ]),
        for (final p in _list)
          Container(
            margin: const EdgeInsets.only(top: 8),
            decoration: cardDecoration(
                color: identical(p, _sel) ? FxColors.light : Colors.white),
            child: ListTile(
              onTap: () => _select(p),
              leading: const CircleAvatar(
                backgroundColor: FxColors.light,
                child: Icon(Icons.local_pharmacy, color: FxColors.maroon),
              ),
              title: Text(p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                  [p.distanceLabel, if (p.address != null) p.address!, if (p.hours != null) p.hours!]
                      .join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5)),
              trailing: IconButton(
                tooltip: 'Cómo llegar',
                onPressed: () => _open(p.directionsUri),
                icon: const Icon(Icons.directions_walk, color: FxColors.maroon),
              ),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
            'Datos de OpenStreetMap: pueden faltar farmacias o tener horarios desactualizados. Estas farmacias no están vinculadas a FarmaExpress.',
            style: TextStyle(fontSize: 11.5, color: FxColors.grey)),
      ],
    );
  }
}
