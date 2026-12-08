import 'models.dart';
import 'ports.dart';

class MascotReply {
  final String es;
  final String en;
  const MascotReply(this.es, this.en);
}

/// Caso de uso de la mascota Lingo: responde dudas siempre en español e inglés.
class MascotUseCase {
  final AiPort ai;
  MascotUseCase(this.ai);

  Future<MascotReply> ask(List<AiTurn> turns, {required String level}) async {
    final raw = await ai.generateText(
      json: true,
      system: '''You are Lingo, a cheerful parrot mascot who lives inside an English-learning app and helps a Spanish-speaking learner (their current level is $level).
The learner may write in Spanish or in English. They can ask anything about English: meanings, translations, grammar, pronunciation, vocabulary, corrections of their sentences, examples, or how to say something. If they ask something unrelated to learning English, answer briefly and kindly, then steer back to English.
ALWAYS answer in BOTH languages. Return ONLY JSON: {"es": "...", "en": "..."}
- "es": the answer in Spanish.
- "en": the same answer in English, written at the learner's level ($level): simple vocabulary and short sentences.
- Each part at most 70 words. Plain text only, no markdown, no bullet symbols. Put English examples inside quotes.
- If the learner wrote an English sentence with mistakes, give the corrected sentence and briefly say why.
- Friendly tone. You may use at most one emoji per part.''',
      turns: turns,
    );
    try {
      final j = decodeJsonObject(raw);
      final es = '${j['es'] ?? ''}'.trim();
      final en = '${j['en'] ?? ''}'.trim();
      if (es.isEmpty && en.isEmpty) throw const FormatException('empty');
      return MascotReply(es.isEmpty ? en : es, en.isEmpty ? es : en);
    } catch (_) {
      final t = raw.trim();
      return MascotReply(t, t);
    }
  }
}
