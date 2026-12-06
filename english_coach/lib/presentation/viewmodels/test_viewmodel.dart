import 'package:flutter/foundation.dart';

import '../../domain/models.dart';
import '../../domain/usecases.dart';
import 'app_viewmodel.dart';

class TestViewModel extends ChangeNotifier {
  final LevelTestUseCase _uc;
  final AppViewModel app;
  final Cefr level;
  TestViewModel(this._uc, this.app, this.level);

  List<Question> questions = [];
  bool loading = true;
  String? error;
  int index = 0;
  int? selected;
  final List<int?> answers = [];
  bool finished = false;
  bool passed = false;
  double score = 0;
  bool _disposed = false;

  void _n() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    finished = false;
    index = 0;
    selected = null;
    answers.clear();
    _n();
    try {
      questions = await _uc(level);
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    _n();
  }

  Question get question => questions[index];

  void select(int i) {
    selected = i;
    _n();
  }

  void next() {
    if (selected == null) return;
    answers.add(selected);
    selected = null;
    if (index + 1 < questions.length) {
      index++;
    } else {
      var ok = 0;
      for (var i = 0; i < questions.length; i++) {
        if (answers[i] == questions[i].answer) ok++;
      }
      score = ok / questions.length;
      passed = app.recordTest(level, score);
      finished = true;
    }
    _n();
  }
}
