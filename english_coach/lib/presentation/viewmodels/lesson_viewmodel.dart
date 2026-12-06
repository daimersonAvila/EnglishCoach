import 'package:flutter/foundation.dart';

import '../../core/app_config.dart';
import '../../domain/models.dart';
import '../../domain/usecases.dart';
import 'app_viewmodel.dart';

enum LessonStage { read, vocab, practice, done }

class LessonViewModel extends ChangeNotifier {
  final GetLessonUseCase _get;
  final AppViewModel app;
  final Topic topic;
  LessonViewModel(this._get, this.app, this.topic);

  Lesson? lesson;
  bool loading = true;
  String? error;
  LessonStage stage = LessonStage.read;

  int qIndex = 0;
  int? selected;
  bool revealed = false;
  int correctCount = 0;
  bool _disposed = false;

  void _n() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load({bool refresh = false}) async {
    loading = true;
    error = null;
    _n();
    try {
      lesson = await _get(topic, refresh: refresh);
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    _n();
  }

  void nextStage() {
    if (stage == LessonStage.read) {
      stage = LessonStage.vocab;
    } else if (stage == LessonStage.vocab) {
      stage = LessonStage.practice;
      qIndex = 0;
      selected = null;
      revealed = false;
      correctCount = 0;
    }
    _n();
  }

  Question get question => lesson!.exercises[qIndex];

  void select(int i) {
    if (revealed) return;
    selected = i;
    _n();
  }

  void check() {
    if (selected == null || revealed) return;
    revealed = true;
    if (selected == question.answer) correctCount++;
    _n();
  }

  void nextQuestion() {
    if (qIndex + 1 < lesson!.exercises.length) {
      qIndex++;
      selected = null;
      revealed = false;
    } else {
      stage = LessonStage.done;
      if (score >= AppConfig.lessonPassScore) app.completeTopic(topic);
    }
    _n();
  }

  double get score =>
      lesson == null || lesson!.exercises.isEmpty ? 0 : correctCount / lesson!.exercises.length;

  void restartPractice() {
    stage = LessonStage.read;
    _n();
  }
}
