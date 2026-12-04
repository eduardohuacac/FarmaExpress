import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Servidor de pre-validación de recetas (API Flask: OpenCV + YOLO + PaddleOCR).
/// Para la demo corre en la PC; el teléfono debe estar en la misma red Wi-Fi.
class OcrConfig {
  /// Cambia la IP por la de tu PC (ipconfig > Dirección IPv4). También se
  /// puede cambiar desde la app, en la pantalla de la receta (ícono de ajustes).
  static String baseUrl = 'http://10.161.104.66:5000';
}

class OcrResult {
  final bool ok;
  final String state; // PENDIENTE_REVISION | RECHAZADA_CALIDAD | EN_DUDA | IMAGEN_INVALIDA | ...
  final String message;
  final int? id;
  final List<String> meds;
  final double? confidence;
  final double? sharpness;
  final String? detector; // yolo | simulado
  final List<String> missing;
  const OcrResult({
    required this.ok,
    required this.state,
    required this.message,
    this.id,
    this.meds = const [],
    this.confidence,
    this.sharpness,
    this.detector,
    this.missing = const [],
  });
}

class OcrException implements Exception {
  final String message;
  OcrException(this.message);
  @override
  String toString() => message;
}

class OcrService {
  static double? _num(Object? v) => v is num ? v.toDouble() : null;

  /// Envía la foto a POST /api/v1/recetas/validar (multipart, campo "imagen").
  static Future<OcrResult> validate(File image) async {
    final uri = Uri.parse('${OcrConfig.baseUrl.trim()}/api/v1/recetas/validar');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final boundary = '----farmaexpress${DateTime.now().microsecondsSinceEpoch}';
      final name = image.path.split(RegExp(r'[\\/]')).last;
      final ext = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpg';
      final mime = ext == 'png'
          ? 'image/png'
          : ext == 'webp'
              ? 'image/webp'
              : 'image/jpeg';
      final fileName = ['jpg', 'jpeg', 'png', 'webp'].contains(ext) ? name : 'receta.jpg';
      final bytes = await image.readAsBytes();

      final body = BytesBuilder();
      void field(String k, String v) => body.add(utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="$k"\r\n\r\n$v\r\n'));
      // Con el modelo YOLO cargado, el servidor ignora estos campos.
      field('simular_firma', 'false');
      field('simular_sello', 'false');
      body.add(utf8.encode('--$boundary\r\nContent-Disposition: form-data; '
          'name="imagen"; filename="$fileName"\r\nContent-Type: $mime\r\n\r\n'));
      body.add(bytes);
      body.add(utf8.encode('\r\n--$boundary--\r\n'));

      final req = await client.postUrl(uri);
      req.headers.set(HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary');
      final data = body.takeBytes();
      req.contentLength = data.length;
      req.add(data);
      // La primera lectura en CPU puede tardar (el servidor carga los modelos).
      final res = await req.close().timeout(const Duration(seconds: 150));
      final text = await res.transform(utf8.decoder).join();
      final json = jsonDecode(text);
      if (json is! Map<String, dynamic>) {
        throw OcrException('Respuesta inesperada del servidor OCR.');
      }
      final d = json['data'] is Map<String, dynamic>
          ? json['data'] as Map<String, dynamic>
          : const <String, dynamic>{};
      final calidad = d['calidad'] is Map ? d['calidad'] as Map : const {};
      final visual = d['validacion_visual'] is Map ? d['validacion_visual'] as Map : const {};
      final ocr = d['ocr'] is Map ? d['ocr'] as Map : const {};
      return OcrResult(
        ok: json['ok'] == true,
        state: '${json['estado'] ?? 'ERROR'}',
        message: '${json['mensaje'] ?? ''}',
        id: d['id'] is int ? d['id'] as int : null,
        meds: [for (final m in (ocr['medicamentos_detectados'] as List? ?? const [])) '$m'],
        confidence: _num(ocr['confianza_ocr']),
        sharpness: _num(calidad['puntaje']),
        detector: visual['modo'] == null ? null : '${visual['modo']}',
        missing: [for (final m in (visual['faltantes'] as List? ?? const [])) '$m'],
      );
    } on OcrException {
      rethrow;
    } on SocketException {
      throw OcrException(
          'No se pudo conectar con el servidor OCR (${OcrConfig.baseUrl}). Revisa que la PC y el teléfono estén en la misma Wi-Fi y que el servidor esté encendido.');
    } on FormatException {
      throw OcrException('El servidor OCR devolvió una respuesta no válida.');
    } catch (_) {
      throw OcrException('El servidor OCR tardó demasiado en responder.');
    } finally {
      client.close(force: true);
    }
  }

  /// Registra la decisión del químico-farmacéutico en el servidor.
  static Future<void> decide(int id, bool approved, {String? note}) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client.postUrl(
          Uri.parse('${OcrConfig.baseUrl.trim()}/api/v1/recetas/$id/decision'));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({
        'estado': approved ? 'APROBADA' : 'RECHAZADA_FARMACEUTICO',
        'observacion': note,
      })));
      await (await req.close()).drain<void>();
    } catch (_) {
      // Sin conexión: la decisión queda solo en la app.
    } finally {
      client.close(force: true);
    }
  }
}
