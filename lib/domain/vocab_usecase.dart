import 'dart:convert';
import 'dart:math';

import 'models.dart';
import 'ports.dart';
import 'vocab_models.dart';

/// Caso de uso de vocabulario: genera el mazo de un tema con Gemini (con caché)
/// y guarda el repaso espaciado (Leitner) en el almacenamiento local.
class VocabUseCase {
  final AiPort ai;
  final StoragePort storage;
  VocabUseCase(this.ai, this.storage);

  static const _days = [0, 1, 3, 7, 14];
  Map<String, dynamic> _srs = {};
  bool _srsLoaded = false;

  Future<void> _loadSrs() async {
    if (_srsLoaded) return;
    try {
      final raw = await storage.read('vocab_srs');
      if (raw != null) _srs = Map<String, dynamic>.from(jsonDecode(raw));
    } catch (_) {}
    _srsLoaded = true;
  }

  List<VocabCard> _parse(Topic t, String raw) {
    final j = decodeJsonObject(raw);
    return ((j['words'] ?? []) as List).map((e) {
      final m = Map<String, dynamic>.from(e);
      final emoji = '${m['emoji']}'.trim();
      return VocabCard(
        topicId: t.id,
        word: '${m['word']}'.trim(),
        meaning: '${m['meaning']}'.trim(),
        example: '${m['example']}'.trim(),
        emoji: emoji.isEmpty || emoji == 'null' ? '📘' : emoji,
      );
    }).where((c) => c.word.isNotEmpty).toList();
  }

  Future<List<VocabCard>> deck(Topic topic, {bool refresh = false}) async {
    final key = 'vocab_${topic.id}';
    String? raw = refresh ? null : await storage.read(key);
    List<VocabCard>? cards;
    if (raw != null) {
      try {
        cards = _parse(topic, raw);
      } catch (_) {}
    }
    if (cards == null || cards.isEmpty) {
      raw = await ai.generateText(
        json: true,
        system: '''You are an ESL teacher creating a picture-based vocabulary deck for a Spanish-speaking learner.
Level: ${topic.level.label}. Topic: ${topic.focus}.
Choose 12 useful, concrete words or short phrases that appear in typical situations of this topic (for grammar topics, choose common verbs/nouns used with that grammar).
Return ONLY JSON: {"words":[{"word":"English word","meaning":"Spanish translation","example":"short example sentence in English","emoji":"ONE single emoji that visually represents the word"}]}
Rules: exactly 12 items, no repeated words, level-appropriate, the emoji must be a single emoji character.''',
        turns: [const AiTurn(true, 'Create the vocabulary deck now.')],
      );
      cards = _parse(topic, raw);
      if (cards.isEmpty) throw const AiException('Vocabulario vacío, intenta de nuevo.');
      await storage.write(key, raw);
    }
    await _loadSrs();
    for (final c in cards) {
      final s = _srs[c.key];
      if (s != null) {
        c.box = (s['b'] ?? 0) as int;
        c.due = (s['d'] ?? 0) as int;
      }
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    cards.sort((a, b) {
      final ad = a.due <= now ? 0 : 1;
      final bd = b.due <= now ? 0 : 1;
      if (ad != bd) return ad - bd;
      return a.box - b.box;
    });
    return cards;
  }

  Future<void> record(VocabCard c, bool correct) async {
    c.box = correct ? min(c.box + 1, 4) : 0;
    c.due = DateTime.now().add(Duration(days: _days[c.box])).millisecondsSinceEpoch;
    _srs[c.key] = {'b': c.box, 'd': c.due};
    await storage.write('vocab_srs', jsonEncode(_srs));
  }
}
