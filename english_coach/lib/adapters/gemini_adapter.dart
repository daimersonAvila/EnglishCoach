import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/app_config.dart';
import '../domain/ports.dart';

/// Adaptador de IA: implementa AiPort usando la API REST de Gemini.
class GeminiAdapter implements AiPort {
  final String Function() keyProvider;
  final String Function() modelProvider;
  GeminiAdapter({required this.keyProvider, required this.modelProvider});

  @override
  Future<String> generateText({
    required String system,
    required List<AiTurn> turns,
    bool json = false,
  }) async {
    final key = keyProvider().trim();
    if (key.isEmpty || key == AppConfig.placeholderKey) {
      throw const AiException('Falta la API key de Gemini. Agrégala en Ajustes o en lib/core/app_config.dart.');
    }
    final model = modelProvider().trim().isEmpty ? AppConfig.geminiModel : modelProvider().trim();
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');

    final body = {
      'systemInstruction': {
        'parts': [
          {'text': system}
        ]
      },
      'contents': [
        for (final t in turns)
          {
            'role': t.user ? 'user' : 'model',
            'parts': [
              {'text': t.text}
            ]
          }
      ],
      'generationConfig': {
        'temperature': json ? 0.7 : 0.8,
        if (json) 'responseMimeType': 'application/json',
      },
    };

    http.Response res;
    try {
      res = await http
          .post(uri,
              headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 60));
    } catch (_) {
      throw const AiException('Sin conexión o tiempo agotado. Revisa tu internet.');
    }

    if (res.statusCode != 200) {
      String msg = 'Error ${res.statusCode}';
      try {
        msg = jsonDecode(utf8.decode(res.bodyBytes))['error']['message'] ?? msg;
      } catch (_) {}
      throw AiException('Gemini: $msg');
    }

    try {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final parts = data['candidates'][0]['content']['parts'] as List;
      return parts.map((p) => p['text'] ?? '').join();
    } catch (_) {
      throw const AiException('Gemini devolvió una respuesta vacía. Intenta de nuevo.');
    }
  }
}
