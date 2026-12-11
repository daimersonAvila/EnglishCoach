import 'dart:convert';

import 'models.dart';
import 'ports.dart';

class ScreenPair {
  final String original;
  final String translated;
  const ScreenPair(this.original, this.translated);
}

/// Traduce de una sola vez todos los textos leídos de la pantalla.
class ScreenTranslateUseCase {
  final AiPort ai;
  ScreenTranslateUseCase(this.ai);

  /// [target] = 'es' (a español) o 'en' (a inglés).
  Future<List<ScreenPair>> translate(List<String> texts, {required String target}) async {
    final lang = target == 'es' ? 'Spanish' : 'English';
    final raw = await ai.generateText(
      json: true,
      system: '''You are a professional translator. The user sends a JSON array with texts read from an app screen.
Translate EVERY item into $lang. If an item is already in $lang, or it is only a number, symbol, code, level label (like A1, B2) or a proper name, return it unchanged.
Keep exactly the same order and exactly the same number of items. Translate naturally, keeping meaning and tone.
Return ONLY JSON: {"t": ["translation 1", "translation 2", ...]}''',
      turns: [AiTurn(true, jsonEncode(texts))],
    );
    final j = decodeJsonObject(raw);
    final list = ((j['t'] ?? []) as List).map((e) => '$e').toList();
    final out = <ScreenPair>[];
    for (var i = 0; i < texts.length; i++) {
      final tr = i < list.length ? list[i].trim() : texts[i];
      out.add(ScreenPair(texts[i], tr.isEmpty ? texts[i] : tr));
    }
    return out;
  }
}
