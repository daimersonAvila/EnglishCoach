import 'dart:convert';

enum Cefr { a1, a2, b1, b2, c1 }

extension CefrX on Cefr {
  String get label => name.toUpperCase();
  Cefr? get next => index + 1 < Cefr.values.length ? Cefr.values[index + 1] : null;
}

class Topic {
  final String id;
  final Cefr level;
  final String titleEn;
  final String titleEs;
  final String focus; // descripción en inglés para el prompt
  const Topic(this.id, this.level, this.titleEn, this.titleEs, this.focus);

  String title(String lang) => lang == 'es' ? titleEs : titleEn;
}

enum Mood { neutral, talking, happy, thinking }

class Tutor {
  final String id; // = prefijo del nombre de las imágenes
  final String name;
  final String roleEn;
  final String roleEs;
  final String persona; // para el prompt
  final String ttsLocale; // ej. en-US
  final String sttLocale; // ej. en_US
  final Cefr minLevel;
  const Tutor({
    required this.id,
    required this.name,
    required this.roleEn,
    required this.roleEs,
    required this.persona,
    required this.ttsLocale,
    required this.sttLocale,
    this.minLevel = Cefr.a1,
  });

  String role(String lang) => lang == 'es' ? roleEs : roleEn;

  /// Ruta exacta del asset para un estado de ánimo.
  String image(Mood m) => 'assets/images/characters/${id}_${m.name}.png';
}

class ChatMessage {
  final bool fromUser;
  final String text;
  final String? correction;
  const ChatMessage({required this.fromUser, required this.text, this.correction});

  ChatMessage withCorrection(String? c) =>
      ChatMessage(fromUser: fromUser, text: text, correction: c);
}

class TutorReply {
  final String reply;
  final String? correction;
  final Mood mood;
  const TutorReply(this.reply, this.correction, this.mood);
}

class VocabItem {
  final String word;
  final String meaning;
  final String example;
  const VocabItem(this.word, this.meaning, this.example);

  factory VocabItem.fromJson(Map<String, dynamic> j) => VocabItem(
        '${j['word'] ?? ''}',
        '${j['meaning'] ?? ''}',
        '${j['example'] ?? ''}',
      );
}

class Question {
  final String question;
  final List<String> options;
  final int answer;
  final String explanation;
  const Question(this.question, this.options, this.answer, this.explanation);

  factory Question.fromJson(Map<String, dynamic> j) {
    final opts = (j['options'] as List).map((e) => '$e').toList();
    var a = j['answer'];
    final idx = a is int ? a : int.tryParse('$a') ?? 0;
    return Question('${j['question'] ?? ''}', opts, idx.clamp(0, opts.length - 1),
        '${j['explanation'] ?? ''}');
  }
}

class Lesson {
  final String inputText;
  final String explanationEs;
  final String explanationEn;
  final List<String> examples;
  final List<VocabItem> vocab;
  final List<Question> exercises;
  const Lesson({
    required this.inputText,
    required this.explanationEs,
    required this.explanationEn,
    required this.examples,
    required this.vocab,
    required this.exercises,
  });

  factory Lesson.fromJson(Map<String, dynamic> j) => Lesson(
        inputText: '${j['inputText'] ?? ''}',
        explanationEs: '${j['explanationEs'] ?? ''}',
        explanationEn: '${j['explanationEn'] ?? ''}',
        examples: ((j['examples'] ?? []) as List).map((e) => '$e').toList(),
        vocab: ((j['vocab'] ?? []) as List)
            .map((e) => VocabItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        exercises: ((j['exercises'] ?? []) as List)
            .map((e) => Question.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  factory Lesson.fromRaw(String raw) => Lesson.fromJson(decodeJsonObject(raw));
}

/// Decodifica la respuesta de Gemini aunque venga envuelta en ```json.
Map<String, dynamic> decodeJsonObject(String raw) {
  var s = raw.trim();
  if (s.startsWith('```')) {
    s = s.replaceFirst(RegExp(r'^```[a-zA-Z]*'), '');
    if (s.endsWith('```')) s = s.substring(0, s.length - 3);
  }
  final start = s.indexOf('{');
  final end = s.lastIndexOf('}');
  if (start >= 0 && end > start) s = s.substring(start, end + 1);
  return Map<String, dynamic>.from(jsonDecode(s));
}
