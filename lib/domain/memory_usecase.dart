import 'dart:convert';

import 'memory_models.dart';
import 'models.dart';
import 'ports.dart';

class CallProgress {
  final int stageBefore;
  final int stageAfter;
  final int calls;
  const CallProgress(this.stageBefore, this.stageAfter, this.calls);
}

/// Guarda y actualiza la memoria de cada personaje después de cada llamada.
class MemoryUseCase {
  final AiPort ai;
  final StoragePort storage;
  MemoryUseCase(this.ai, this.storage);

  String _key(String id) => 'tutor_memory_$id';

  Future<TutorMemory> load(String tutorId) async {
    try {
      final raw = await storage.read(_key(tutorId));
      if (raw != null && raw.isNotEmpty) {
        return TutorMemory.fromJson(tutorId, Map<String, dynamic>.from(jsonDecode(raw)));
      }
    } catch (_) {}
    return TutorMemory(tutorId);
  }

  Future<void> save(TutorMemory m) => storage.write(_key(m.tutorId), jsonEncode(m.toJson()));

  /// Preguntas que hizo el personaje en esta conversación.
  static List<String> questionsFrom(List<ChatMessage> history) {
    final out = <String>[];
    final re = RegExp(r'[^.!?\n]*\?');
    for (final m in history) {
      if (m.fromUser) continue;
      for (final x in re.allMatches(m.text)) {
        final q = x.group(0)!.trim();
        if (q.length >= 8) out.add(q);
      }
    }
    return out;
  }

  List<String> _cap(List<String> l, int max) =>
      l.length > max ? l.sublist(l.length - max) : l;

  List<String> _strings(dynamic v) =>
      v is List ? v.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList() : <String>[];

  /// Actualiza la memoria con la llamada que acaba de terminar.
  /// Devuelve null si el estudiante no habló (no cuenta como llamada).
  Future<CallProgress?> updateAfterCall({
    required Tutor tutor,
    required Topic topic,
    required List<ChatMessage> history,
    required TutorMemory previous,
  }) async {
    final userTurns = history.where((m) => m.fromUser).length;
    if (userTurns == 0) return null;

    final m = previous;
    final before = m.stage;
    m.calls += 1;
    m.lastCall = DateTime.now().toIso8601String();

    // 1) Preguntas ya hechas (local, sin IA).
    final seen = m.asked.map((e) => e.toLowerCase()).toSet();
    for (final q in questionsFrom(history)) {
      if (seen.add(q.toLowerCase())) m.asked.add(q);
    }
    m.asked = _cap(m.asked, 40);
    if (!m.topics.contains(topic.titleEn)) m.topics.add(topic.titleEn);

    // 2) Resumen y desempeño con Gemini (si falla, se guarda lo local).
    var performance = 3;
    try {
      final convo = history
          .map((c) => '${c.fromUser ? "Learner" : tutor.name}: ${c.text}'
              '${c.correction != null ? "  [correction: ${c.correction}]" : ""}')
          .join('\n');
      final raw = await ai.generateText(
        json: true,
        system: '''You maintain the memory file of ${tutor.name} (an English tutor) about a Spanish-speaking learner (CEFR level ${topic.level.label}).
Merge the PREVIOUS MEMORY with the call below. Keep earlier information unless it is contradicted.
Return ONLY JSON:
{"summary":"max 80 words, in English: who the learner is, what you talked about and how they are doing",
 "facts":["up to 8 short personal facts the learner shared: name, job, hobbies, family, city, goals"],
 "weak_points":["up to 5 recurring mistakes or grammar points to revisit"],
 "topics":["up to 10 conversation topics already covered"],
 "performance": 1-5}
"performance" rates how well the learner did in THIS call for their level (1 = struggled a lot, 3 = ok, 5 = excellent, spoke fluently and with few mistakes).''',
        turns: [
          AiTurn(
              true,
              'PREVIOUS MEMORY:\n${jsonEncode({
                    'summary': m.summary,
                    'facts': m.facts,
                    'weak_points': m.weakPoints,
                    'topics': m.topics,
                  })}\n\nCALL (topic: ${topic.focus}):\n$convo')
        ],
      );
      final j = decodeJsonObject(raw);
      final s = '${j['summary'] ?? ''}'.trim();
      if (s.isNotEmpty) m.summary = s;
      final f = _strings(j['facts']);
      if (f.isNotEmpty) m.facts = _cap(f, 12);
      final w = _strings(j['weak_points']);
      if (w.isNotEmpty) m.weakPoints = _cap(w, 8);
      final t = _strings(j['topics']);
      if (t.isNotEmpty) m.topics = _cap(t, 15);
      final p = ((j['performance'] ?? 3) as num).toInt();
      performance = p < 1 ? 1 : (p > 5 ? 5 : p);
    } catch (_) {}

    // 3) Nivel de conversación (1..10): sube si lo hiciste bien.
    if (userTurns >= 3) {
      if (performance >= 5 && userTurns >= 6) {
        m.stage = m.stage + 2 > 10 ? 10 : m.stage + 2;
      } else if (performance >= 4) {
        m.stage = m.stage + 1 > 10 ? 10 : m.stage + 1;
      } else if (performance <= 1) {
        m.stage = m.stage - 1 < 1 ? 1 : m.stage - 1;
      }
    }

    await save(m);
    return CallProgress(before, m.stage, m.calls);
  }
}
