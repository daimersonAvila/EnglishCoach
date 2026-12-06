import 'package:flutter/foundation.dart';

import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/vocab_models.dart';
import '../../domain/vocab_usecase.dart';
import 'app_viewmodel.dart';

enum VocabMode { learn, quiz }

class VocabViewModel extends ChangeNotifier {
  final VocabUseCase _uc;
  final SpeechPort _speech;
  final AppViewModel app;
  final Topic topic;
  VocabViewModel(this._uc, this._speech, this.app, this.topic);

  List<VocabCard> cards = [];
  bool loading = true;
  String? error;
  VocabMode mode = VocabMode.learn;
  int index = 0;
  bool flipped = false;
  bool finished = false;
  int known = 0;

  // quiz
  List<String> options = [];
  String? selected;
  bool revealed = false;
  int correct = 0;

  bool _disposed = false;
  void _n() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _speech.stopSpeaking();
    super.dispose();
  }

  Future<void> load({bool refresh = false}) async {
    loading = true;
    error = null;
    _n();
    try {
      cards = await _uc.deck(topic, refresh: refresh);
      _reset();
    } catch (e) {
      error = e.toString();
    }
    loading = false;
    _n();
  }

  void _reset() {
    index = 0;
    flipped = false;
    finished = false;
    known = 0;
    correct = 0;
    selected = null;
    revealed = false;
    if (mode == VocabMode.quiz) _buildOptions();
  }

  VocabCard get card => cards[index];

  void setMode(VocabMode m) {
    mode = m;
    if (m == VocabMode.quiz) cards.shuffle();
    _reset();
    _n();
  }

  void restart() {
    if (mode == VocabMode.quiz) cards.shuffle();
    _reset();
    _n();
  }

  void flip() {
    flipped = !flipped;
    _n();
  }

  Future<void> answerLearn(bool knew) async {
    await _uc.record(card, knew);
    if (knew) known++;
    _advance();
  }

  void _buildOptions() {
    final others = cards.where((c) => c.word != card.word).map((c) => c.word).toList()..shuffle();
    options = [card.word, ...others.take(3)]..shuffle();
  }

  Future<void> pick(String word) async {
    if (revealed) return;
    selected = word;
    revealed = true;
    final ok = word == card.word;
    if (ok) correct++;
    _n();
    await _uc.record(card, ok);
  }

  void next() => _advance();

  void _advance() {
    if (index + 1 < cards.length) {
      index++;
      flipped = false;
      selected = null;
      revealed = false;
      if (mode == VocabMode.quiz) _buildOptions();
    } else {
      finished = true;
    }
    _n();
  }

  Future<void> speak(String text) async {
    try {
      await _speech.speak(text, 'en-US', speed: app.speed);
    } catch (_) {}
  }
}
