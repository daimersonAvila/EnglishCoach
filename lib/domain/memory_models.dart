/// Memoria de un personaje sobre el estudiante (se guarda en el dispositivo).
class TutorMemory {
  final String tutorId;
  int calls; // llamadas hechas con este personaje
  int stage; // nivel de conversación 1..10 (dentro del nivel CEFR)
  String summary; // resumen en inglés de lo hablado y cómo va el estudiante
  List<String> facts; // datos personales que contó (trabajo, hobbies, ciudad...)
  List<String> weakPoints; // errores frecuentes para repasar
  List<String> topics; // temas ya conversados
  List<String> asked; // preguntas que el personaje ya hizo (para no repetirlas)
  String lastCall; // ISO 8601

  TutorMemory(
    this.tutorId, {
    this.calls = 0,
    this.stage = 1,
    this.summary = '',
    List<String>? facts,
    List<String>? weakPoints,
    List<String>? topics,
    List<String>? asked,
    this.lastCall = '',
  })  : facts = facts ?? [],
        weakPoints = weakPoints ?? [],
        topics = topics ?? [],
        asked = asked ?? [];

  bool get isEmpty => calls == 0;

  Map<String, dynamic> toJson() => {
        'calls': calls,
        'stage': stage,
        'summary': summary,
        'facts': facts,
        'weakPoints': weakPoints,
        'topics': topics,
        'asked': asked,
        'lastCall': lastCall,
      };

  static List<String> _list(dynamic v) =>
      v is List ? v.map((e) => '$e').toList() : <String>[];

  factory TutorMemory.fromJson(String id, Map<String, dynamic> j) {
    final st = ((j['stage'] ?? 1) as num).toInt();
    return TutorMemory(
      id,
      calls: ((j['calls'] ?? 0) as num).toInt(),
      stage: st < 1 ? 1 : (st > 10 ? 10 : st),
      summary: '${j['summary'] ?? ''}',
      facts: _list(j['facts']),
      weakPoints: _list(j['weakPoints']),
      topics: _list(j['topics']),
      asked: _list(j['asked']),
      lastCall: '${j['lastCall'] ?? ''}',
    );
  }
}

/// Instrucciones de dificultad según el nivel de conversación (1..10).
String stageGuidance(int s) {
  if (s <= 3) {
    return 'Keep it EASY for the level: slow pace, short and simple sentences, familiar vocabulary, and give the learner lots of support and encouragement.';
  }
  if (s <= 6) {
    return 'Standard difficulty for the level: ask follow-up questions, expect answers of 1-3 sentences, and introduce a few new words.';
  }
  if (s <= 8) {
    return 'CHALLENGING for the level: ask the learner to give reasons and opinions, tell short stories, and use less common vocabulary and more varied structures.';
  }
  return 'STRETCH: speak more naturally, use richer vocabulary and, gently, structures from the next CEFR level; ask open-ended questions that need longer answers, and give more precise corrections.';
}
