import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import 'osm_service.dart';

/// Mapa real (OpenStreetMap) que solo muestra la ubicación del usuario.
/// No busca farmacias: eso se hace al abrir "Ver farmacias reales cerca de mí".
class LocationPreviewMap extends StatefulWidget {
  final double height;
  final VoidCallback? onTap;
  const LocationPreviewMap({super.key, this.height = 190, this.onTap});
  @override
  State<LocationPreviewMap> createState() => _LocationPreviewMapState();
}

class _LocationPreviewMapState extends State<LocationPreviewMap> {
  static const _z = 16;
  static const _ts = 256.0;
  // Se recuerda durante la sesión para no volver a pedir el GPS.
  static UserLocation? _cached;
  UserLocation? _loc = _cached;

  @override
  void initState() {
    super.initState();
    if (_loc == null) _locate();
  }

  Future<void> _locate() async {
    final l = await OsmService.locate();
    _cached = l;
    if (mounted) setState(() => _loc = l);
  }

  static double _world() => _ts * (1 << _z);
  static double _wx(double lon) => (lon + 180) / 360 * _world();
  static double _wy(double lat) {
    final r = lat * math.pi / 180;
    return (1 - math.log(math.tan(r) + 1 / math.cos(r)) / math.pi) / 2 * _world();
  }

  @override
  Widget build(BuildContext context) {
    final loc = _loc;
    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: loc == null
              ? Container(
                  color: FxColors.light,
                  alignment: Alignment.center,
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: FxColors.maroon)),
                    SizedBox(width: 10),
                    Text('Ubicándote…', style: TextStyle(color: FxColors.grey)),
                  ]),
                )
              : LayoutBuilder(builder: (context, c) {
                  final w = c.maxWidth, h = c.maxHeight;
                  final left = _wx(loc.lon) - w / 2;
                  final top = _wy(loc.lat) - h / 2;
                  final tx0 = (left / _ts).floor(), tx1 = ((left + w) / _ts).floor();
                  final ty0 = (top / _ts).floor(), ty1 = ((top + h) / _ts).floor();
                  return Stack(children: [
                    Positioned.fill(child: Container(color: FxColors.light)),
                    for (var tx = tx0; tx <= tx1; tx++)
                      for (var ty = ty0; ty <= ty1; ty++)
                        Positioned(
                          left: tx * _ts - left,
                          top: ty * _ts - top,
                          width: _ts,
                          height: _ts,
                          child: Image.network(
                            'https://tile.openstreetmap.org/$_z/$tx/$ty.png',
                            headers: const {'User-Agent': OsmService.userAgent},
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                    // Punto del usuario
                    Positioned(
                      left: w / 2 - 11,
                      top: h / 2 - 11,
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
                                spreadRadius: 6)
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      bottom: 10,
                      child: Container(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(color: Color(0x22000000), blurRadius: 4)
                          ],
                        ),
                        child: Text(
                            loc.approximate ? 'Ubicación aproximada · Wanchaq' : 'Tú estás aquí',
                            style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: FxColors.dark)),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        color: Colors.white.withValues(alpha: 0.85),
                        child: const Text('© OpenStreetMap',
                            style: TextStyle(fontSize: 9.5, color: FxColors.dark)),
                      ),
                    ),
                  ]);
                }),
        ),
      ),
    );
  }
}
