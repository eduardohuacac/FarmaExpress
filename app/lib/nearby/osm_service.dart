import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:geolocator/geolocator.dart';

/// Farmacias reales alrededor del usuario, desde OpenStreetMap (Overpass API).
/// No se guardan ni se cruzan con la base de datos de FarmaExpress.
class OsmPharmacy {
  final String name;
  final double lat;
  final double lon;
  final String? hours;
  final String? address;
  final String? phone;
  final double distanceM;
  const OsmPharmacy({
    required this.name,
    required this.lat,
    required this.lon,
    required this.distanceM,
    this.hours,
    this.address,
    this.phone,
  });

  String get distanceLabel => distanceM < 1000
      ? '${distanceM.round()} m'
      : '${(distanceM / 1000).toStringAsFixed(1)} km';

  Uri get googleMapsUri => Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('$lat,$lon')}');

  Uri get directionsUri => Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon&travelmode=walking');
}

class UserLocation {
  final double lat;
  final double lon;
  final bool approximate; // true = no se obtuvo el GPS (se usa Wanchaq)
  final String? note;
  const UserLocation(this.lat, this.lon, {this.approximate = false, this.note});
}

class NearbyException implements Exception {
  final String message;
  NearbyException(this.message);
  @override
  String toString() => message;
}

class OsmService {
  /// Centro de Wanchaq (Cusco), usado si no hay permiso o señal de GPS.
  static const fallback = UserLocation(-13.5226, -71.9673,
      approximate: true, note: 'Ubicación aproximada: Wanchaq, Cusco');

  static const userAgent =
      'FarmaExpress/1.0 (prototipo academico UAC; com.farmaexpress.farmaexpress)';

  static Future<UserLocation> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const UserLocation(-13.5226, -71.9673,
            approximate: true,
            note: 'El GPS está apagado. Mostrando Wanchaq, Cusco.');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return const UserLocation(-13.5226, -71.9673,
            approximate: true,
            note: 'Sin permiso de ubicación. Mostrando Wanchaq, Cusco.');
      }
      // Primero la última ubicación conocida (instantánea) si es reciente.
      Position? pos = await Geolocator.getLastKnownPosition();
      final fresh = pos != null &&
          DateTime.now().difference(pos.timestamp).inMinutes < 5;
      if (!fresh) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 8)),
          );
        } catch (_) {
          // Se queda con la última conocida, si había.
        }
      }
      if (pos == null) return fallback;
      return UserLocation(pos.latitude, pos.longitude);
    } catch (_) {
      return fallback;
    }
  }

  static double distanceM(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  static const _overpass = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  // Resultados ya buscados en esta sesión (clave: posición redondeada ~100 m).
  static final Map<String, List<OsmPharmacy>> _cache = {};

  /// Consulta varias fuentes en paralelo y usa la primera que traiga farmacias.
  static Future<List<OsmPharmacy>> pharmaciesAround(UserLocation at,
      {int radiusM = 1200}) async {
    final key = '${at.lat.toStringAsFixed(3)},${at.lon.toStringAsFixed(3)},$radiusM';
    final cached = _cache[key];
    if (cached != null) return cached;

    final sources = <Future<List<OsmPharmacy>>>[
      for (final url in _overpass) _fromOverpass(url, at, radiusM),
      _fromNominatim(at, radiusM),
    ];
    final done = Completer<List<OsmPharmacy>>();
    var pending = sources.length;
    List<OsmPharmacy>? emptyResult;
    Object? lastError;
    for (final f in sources) {
      f.then((list) {
        if (done.isCompleted) return;
        if (list.isNotEmpty) {
          done.complete(list);
        } else {
          emptyResult = list;
        }
      }, onError: (Object e) {
        lastError = e;
      }).whenComplete(() {
        pending--;
        if (pending == 0 && !done.isCompleted) {
          final empty = emptyResult;
          if (empty != null) {
            done.complete(empty);
          } else {
            done.completeError(NearbyException(
                'No se pudieron cargar las farmacias de OpenStreetMap ($lastError). Revisa tu conexión o usa el botón de Google Maps.'));
          }
        }
      });
    }
    final result = await done.future;
    if (result.isNotEmpty) _cache[key] = result;
    return result;
  }

  static Future<String> _request(Uri uri,
      {String? formBody, Duration timeout = const Duration(seconds: 15)}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = formBody == null ? await client.getUrl(uri) : await client.postUrl(uri);
      req.headers.set(HttpHeaders.userAgentHeader, userAgent);
      req.headers.set(HttpHeaders.acceptLanguageHeader, 'es');
      if (formBody != null) {
        req.headers.contentType =
            ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
        req.write(formBody);
      }
      final res = await req.close().timeout(timeout);
      final body = await res.transform(utf8.decoder).join().timeout(timeout);
      if (res.statusCode != 200) throw NearbyException('HTTP ${res.statusCode}');
      return body;
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<OsmPharmacy>> _fromOverpass(
      String url, UserLocation at, int radiusM) async {
    final q = '[out:json][timeout:12];'
        '(node["amenity"="pharmacy"](around:$radiusM,${at.lat},${at.lon});'
        'way["amenity"="pharmacy"](around:$radiusM,${at.lat},${at.lon}););'
        'out center tags 60;';
    final body = await _request(Uri.parse(url),
        formBody: 'data=${Uri.encodeQueryComponent(q)}');
    final json = jsonDecode(body) as Map<String, dynamic>;
    final out = <OsmPharmacy>[];
    for (final e in (json['elements'] as List? ?? const [])) {
      if (e is! Map) continue;
      final center = e['center'] is Map ? e['center'] as Map : e;
      final lat = (center['lat'] as num?)?.toDouble();
      final lon = (center['lon'] as num?)?.toDouble();
      if (lat == null || lon == null) continue;
      final tags = e['tags'] is Map ? e['tags'] as Map : const {};
      final street = tags['addr:street'];
      final number = tags['addr:housenumber'];
      out.add(OsmPharmacy(
        name: '${tags['name'] ?? tags['brand'] ?? 'Farmacia sin nombre'}',
        lat: lat,
        lon: lon,
        hours: tags['opening_hours'] as String?,
        address: street == null ? null : '$street${number == null ? '' : ' $number'}',
        phone: (tags['phone'] ?? tags['contact:phone']) as String?,
        distanceM: distanceM(at.lat, at.lon, lat, lon),
      ));
    }
    out.sort((a, b) => a.distanceM.compareTo(b.distanceM));
    return out;
  }

  /// Buscador de OpenStreetMap (Nominatim): suele responder más rápido.
  static Future<List<OsmPharmacy>> _fromNominatim(
      UserLocation at, int radiusM) async {
    final dLat = radiusM / 111320;
    final dLon = radiusM / (111320 * math.cos(at.lat * math.pi / 180));
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'amenity': 'pharmacy',
      'format': 'jsonv2',
      'limit': '50',
      'addressdetails': '1',
      'extratags': '1',
      'bounded': '1',
      'viewbox':
          '${at.lon - dLon},${at.lat + dLat},${at.lon + dLon},${at.lat - dLat}',
    });
    final body = await _request(uri);
    final list = jsonDecode(body) as List;
    final out = <OsmPharmacy>[];
    for (final e in list) {
      if (e is! Map) continue;
      final lat = double.tryParse('${e['lat']}');
      final lon = double.tryParse('${e['lon']}');
      if (lat == null || lon == null) continue;
      final d = distanceM(at.lat, at.lon, lat, lon);
      if (d > radiusM * 1.1) continue;
      final addr = e['address'] is Map ? e['address'] as Map : const {};
      final extra = e['extratags'] is Map ? e['extratags'] as Map : const {};
      final road = addr['road'];
      final number = addr['house_number'];
      final name = '${e['name'] ?? ''}'.trim();
      out.add(OsmPharmacy(
        name: name.isEmpty ? 'Farmacia sin nombre' : name,
        lat: lat,
        lon: lon,
        hours: extra['opening_hours'] as String?,
        address: road == null ? null : '$road${number == null ? '' : ' $number'}',
        phone: (extra['phone'] ?? extra['contact:phone']) as String?,
        distanceM: d,
      ));
    }
    out.sort((a, b) => a.distanceM.compareTo(b.distanceM));
    return out;
  }
}
