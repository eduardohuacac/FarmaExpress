import 'dart:convert';
import 'dart:io';
import 'assistant_config.dart';

class FarmiaProduct {
  final String id;
  final String name;
  final String reason;
  const FarmiaProduct(this.id, this.name, this.reason);
}

/// Respuesta estructurada del agente FarmIA (n8n).
class FarmiaReply {
  final String type; // recomendacion | derivar | pregunta | informacion
  final String message;
  final List<FarmiaProduct> products;
  final List<String> cautions;
  final String? specialist;
  final String notice;
  const FarmiaReply({
    required this.type,
    required this.message,
    required this.products,
    required this.cautions,
    required this.specialist,
    required this.notice,
  });

  factory FarmiaReply.fromJson(Map<String, dynamic> j) => FarmiaReply(
        type: '${j['tipo'] ?? 'informacion'}',
        message: '${j['mensaje'] ?? ''}',
        products: [
          for (final p in (j['productos'] as List? ?? const []))
            if (p is Map)
              FarmiaProduct('${p['id']}', '${p['nombre'] ?? p['id']}',
                  '${p['motivo'] ?? ''}'),
        ],
        cautions: [
          for (final c in (j['precauciones'] as List? ?? const [])) '$c'
        ],
        specialist: j['especialista'] == null ? null : '${j['especialista']}',
        notice: '${j['aviso'] ?? 'Orientación general. No reemplaza la consulta médica.'}',
      );

  bool get isEmergency =>
      (specialist ?? '').toLowerCase().contains('emergencia');
}

class FarmiaException implements Exception {
  final String message;
  FarmiaException(this.message);
  @override
  String toString() => message;
}

class FarmiaService {
  static bool get isConfigured => farmiaWebhookUrl.trim().isNotEmpty;

  static Future<FarmiaReply> ask({
    required String message,
    required String sessionId,
    String? age,
    String? allergies,
  }) async {
    if (!isConfigured) {
      throw FarmiaException(
          'FarmIA aún no está conectado: falta pegar la URL del webhook de n8n en assistant_config.dart.');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    try {
      final req = await client.postUrl(Uri.parse(farmiaWebhookUrl.trim()));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({
        'mensaje': message,
        'sessionId': sessionId,
        'perfil': {
          if (age != null && age.isNotEmpty) 'edad': age,
          if (allergies != null && allergies.isNotEmpty) 'alergias': allergies,
        },
      })));
      final res = await req.close().timeout(const Duration(seconds: 60));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) {
        throw FarmiaException(
            'FarmIA no respondió (código ${res.statusCode}). Verifica que el workflow esté activo.');
      }
      final data = jsonDecode(body);
      final map = data is List && data.isNotEmpty ? data.first : data;
      if (map is! Map<String, dynamic>) {
        throw FarmiaException('Respuesta inesperada del asistente.');
      }
      return FarmiaReply.fromJson(map);
    } on FarmiaException {
      rethrow;
    } on SocketException {
      throw FarmiaException('Sin conexión a internet. Intenta de nuevo.');
    } on FormatException {
      throw FarmiaException('Respuesta inesperada del asistente.');
    } catch (_) {
      throw FarmiaException('FarmIA tardó demasiado en responder. Intenta de nuevo.');
    } finally {
      client.close();
    }
  }
}
