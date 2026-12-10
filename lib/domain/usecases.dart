import 'curriculum.dart';
import 'memory_models.dart';
import 'models.dart';
import 'ports.dart';

/// CASOS DE USO: orquestan los puertos. No dependen de Flutter ni de Gemini.

String _level(Cefr l) => l.label;

class GetLessonUseCase {
  final AiPort ai;
  final StoragePort storage;
  GetLessonUseCase(this.ai, this.storage);

  Future<Lesson> call(Topic topic, {bool refresh = false}) async {
    final key = 'lesson_${topic.id}';
    if (!refresh) {
      final cached = await storage.read(key);
      if (cached != null) {
        try {
          return Lesson.fromRaw(cached);
        } catch (_) {}
      }
    }
    final raw = await ai.generateText(
      json: true,
      system: '''You are an expert CEFR ESL curriculum designer teaching a Spanish-speaking adult.
Create a complete lesson at level ${_level(topic.level)} about: ${topic.focus}.
Follow this method: (1) comprehensible input slightly above the learner's level, (2) a short clear rule, (3) vocabulary, (4) controlled practice.
Return ONLY valid JSON with exactly this shape:
{
 "inputText": "a short natural text or dialogue (60-110 words) in English that uses the target structure several times",
 "explanationEs": "clear explanation in Spanish: the rule, how to form it, when to use it, and 2 common mistakes of Spanish speakers. Plain text, no markdown symbols",
 "explanationEn": "the same explanation in simple English suited to ${_level(topic.level)}. Plain text, no markdown symbols",
 "examples": ["5 example sentences in English"],
 "vocab": [{"word":"", "meaning":"meaning in Spanish", "example":"example sentence in English"}],
 "exercises": [{"question":"", "options":["","","",""], "answer":0, "explanation":"short explanation in Spanish"}]
}
Rules: exactly 8 vocab items, exactly 6 exercises, each exercise has 4 options and "answer" is the zero-based index of the correct option. Vary the position of the correct answer.''',
      turns: [AiTurn(true, 'Create the lesson now.')],
    );
    final lesson = Lesson.fromRaw(raw); // valida el formato antes de guardar
    if (lesson.exercises.isEmpty) throw const AiException('Lección vacía, intenta de nuevo.');
    await storage.write(key, raw);
    return lesson;
  }
}

class ChatUseCase {
  final AiPort ai;
  ChatUseCase(this.ai);

  /// Bloque de memoria + nivel de conversación que se agrega al prompt del tutor.
  String _memoryBlock(TutorMemory? m) {
    final stage = m?.stage ?? 1;
    final b = StringBuffer();
    if (m != null && !m.isEmpty) {
      b.writeln(
          'MEMORY FROM PREVIOUS CALLS (this is call #${m.calls + 1} with this learner; you already know them, so do not introduce yourself from scratch):');
      if (m.summary.isNotEmpty) b.writeln('- Summary: ${m.summary}');
      if (m.facts.isNotEmpty) b.writeln('- Facts about the learner: ${m.facts.join('; ')}');
      if (m.weakPoints.isNotEmpty) {
        b.writeln('- Weak points to gently revisit: ${m.weakPoints.join('; ')}');
      }
      if (m.topics.isNotEmpty) b.writeln('- Topics already covered: ${m.topics.join('; ')}');
      if (m.asked.isNotEmpty) {
        final recent = m.asked.length > 25 ? m.asked.sublist(m.asked.length - 25) : m.asked;
        b.writeln(
            '- Questions you already asked in earlier calls (NEVER repeat or rephrase them, ask NEW ones): ${recent.join(' | ')}');
      }
    }
    b.writeln('CONVERSATION STAGE: $stage of 10 within this CEFR level. ${stageGuidance(stage)}');
    return b.toString();
  }

  String _system(Tutor tutor, Topic topic, TutorMemory? memory) => '''You are ${tutor.name}, ${tutor.persona}.
You are having a spoken-style conversation with a Spanish-speaking English learner at CEFR level ${_level(topic.level)}.
Lesson topic to practise: ${topic.focus}.
${_memoryBlock(memory)}
Rules:
- Speak ONLY English, at level ${_level(topic.level)} (short, clear sentences; vocabulary and grammar appropriate to that level).
- Keep each reply to 1-3 sentences and always end with a question or prompt that keeps the learner talking.
- At level A1: use very short, simple sentences (maximum 8 words), present simple and basic everyday words only, no idioms, and repeat key words so the learner can copy them.
- Stay in character and steer the conversation so the learner practises the lesson topic.
- If the learner's last message contains mistakes, put the corrected sentence plus a brief explanation IN SPANISH in "correction". If there are no mistakes, use null. Do not correct punctuation or capital letters from speech recognition.
- If the learner writes in Spanish, answer in simple English and gently invite them to try in English.
- "mood" must be one of: "happy", "neutral", "thinking".
Return ONLY JSON: {"reply": "...", "correction": null, "mood": "happy"}''';

  Future<TutorReply> reply({
    required Tutor tutor,
    required Topic topic,
    required List<ChatMessage> history,
    TutorMemory? memory,
  }) async {
    final returning = memory != null && !memory.isEmpty;
    final turns = <AiTurn>[
      AiTurn(
          true,
          returning
              ? '(Start the call: welcome the learner back warmly and briefly mention something from your memory of them. Do NOT introduce yourself from scratch and do NOT repeat any question you asked before. Then ask one NEW question.)'
              : '(Start the conversation with a short greeting in character and your first question.)'),
      ...history.map((m) => AiTurn(m.fromUser, m.text)),
    ];
    final raw = await ai.generateText(system: _system(tutor, topic, memory), turns: turns, json: true);
    try {
      final j = decodeJsonObject(raw);
      final c = j['correction'];
      final correction = (c == null || '$c'.trim().isEmpty || '$c'.toLowerCase() == 'null') ? null : '$c';
      final mood = switch ('${j['mood']}') {
        'happy' => Mood.happy,
        'thinking' => Mood.thinking,
        _ => Mood.neutral,
      };
      return TutorReply('${j['reply']}', correction, mood);
    } catch (_) {
      return TutorReply(raw, null, Mood.neutral);
    }
  }

  Future<String> summary({
    required Topic topic,
    required List<ChatMessage> history,
    required String lang,
  }) {
    final convo = history.map((m) => '${m.fromUser ? "Learner" : "Tutor"}: ${m.text}'
        '${m.correction != null ? "  [correction: ${m.correction}]" : ""}').join('\n');
    return ai.generateText(
      system: 'You are an English coach. Write in ${lang == 'es' ? 'Spanish' : 'English'}. '
          'Plain text, no markdown symbols, short bullet-like lines starting with "-".',
      turns: [
        AiTurn(
            true,
            'Level ${_level(topic.level)}, topic: ${topic.focus}.\nConversation:\n$convo\n\n'
            'Give: 1) what the learner did well, 2) the 3 most important mistakes with the correct form, '
            '3) 5 useful words or phrases to review, 4) one tip for next time.')
      ],
    );
  }
}

class LevelTestUseCase {
  final AiPort ai;
  LevelTestUseCase(this.ai);

  Future<List<Question>> call(Cefr level) async {
    final topics = Curriculum.of(level).map((t) => t.focus).join('; ');
    final raw = await ai.generateText(
      json: true,
      system: '''You are a CEFR examiner. Create a placement/progress test for level ${_level(level)}.
Cover these topics: $topics.
Return ONLY JSON: {"questions":[{"question":"","options":["","","",""],"answer":0,"explanation":"short explanation in Spanish"}]}
Rules: exactly 10 multiple-choice questions mixing grammar, vocabulary and short reading comprehension (include the short text inside the question when needed). 4 options each, "answer" is the zero-based index. Vary the correct position. Difficulty must match ${_level(level)}.''',
      turns: [AiTurn(true, 'Generate the test.')],
    );
    final j = decodeJsonObject(raw);
    final qs = ((j['questions'] ?? []) as List)
        .map((e) => Question.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    if (qs.length < 5) throw const AiException('Test incompleto, intenta de nuevo.');
    return qs;
  }
}

class UseCases {
  final GetLessonUseCase lesson;
  final ChatUseCase chat;
  final LevelTestUseCase test;
  UseCases(this.lesson, this.chat, this.test);
}
