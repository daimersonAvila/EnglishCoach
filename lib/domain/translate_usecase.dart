import 'dart:convert';

import 'ports.dart';

/// Traduce una palabra en inglés al español usando el contexto de la frase.
/// Guarda las traducciones en caché (memoria + almacenamiento local) para no
/// volver a llamar a Gemini por la misma palabra.
class TranslateUseCase {
  final AiPort ai;
  final StoragePort storage;
  TranslateUseCase(this.ai, this.storage);

  final Map<String, String> _cache = {};
  final Map<String, Future<String>> _pending = {};
  bool _loaded = false;

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await storage.read('word_cache');
      if (raw != null) {
        final m = Map<String, dynamic>.from(jsonDecode(raw));
        m.forEach((k, v) => _cache[k] = '$v');
      }
    } catch (_) {}
  }

  Future<String> translate(String word, {String context = ''}) async {
    await _load();
    final key = word.toLowerCase().trim();
    final hit = _cache[key];
    if (hit != null) return hit;
    final running = _pending[key];
    if (running != null) return running;
    final f = _fetch(key, word, context);
    _pending[key] = f;
    try {
      return await f;
    } finally {
      _pending.remove(key);
    }
  }

  Future<String> _fetch(String key, String word, String context) async {
    final raw = await ai.generateText(
      system: 'You are an English-Spanish dictionary for a language learner. '
          'Reply with ONLY the Spanish translation of the given English word as it is used in the sentence. '
          'Maximum 4 words, no quotes, no explanation, no punctuation at the end. '
          'If the word is an inflected verb form, give the meaning and the infinitive in parentheses, '
          'for example: going -> yendo (ir).',
      turns: [AiTurn(true, 'Word: "$word"\nSentence: "$context"')],
    );
    final t = raw
        .trim()
        .split('\n')
        .first
        .replaceAll(RegExp(r'^["“”\s]+|["“”\s.]+$'), '');
    if (t.isEmpty) throw const AiException('Sin traducción');
    _cache[key] = t;
    if (_cache.length > 3000) _cache.remove(_cache.keys.first);
    try {
      await storage.write('word_cache', jsonEncode(_cache));
    } catch (_) {}
    return t;
  }
}
