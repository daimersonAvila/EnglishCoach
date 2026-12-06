import 'package:flutter/foundation.dart';

import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/usecases.dart';
import 'app_viewmodel.dart';

class ChatViewModel extends ChangeNotifier {
  final ChatUseCase _chat;
  final SpeechPort _speech;
  final AppViewModel app;
  final Tutor tutor;
  final Topic topic;
  ChatViewModel(this._chat, this._speech, this.app, this.tutor, this.topic);

  final List<ChatMessage> messages = [];
  bool sending = false;
  bool listening = false;
  String draft = '';
  Mood mood = Mood.neutral;
  String? error;
  bool micError = false;
  bool _disposed = false;

  void _n() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _speech.stopSpeaking();
    _speech.stopListening();
    super.dispose();
  }

  Future<void> start() => _ask();

  Future<void> retry() => _ask();

  Future<void> send(String text) async {
    text = text.trim();
    if (text.isEmpty || sending) return;
    await _speech.stopSpeaking();
    messages.add(ChatMessage(fromUser: true, text: text));
    _n();
    await _ask();
  }

  Future<void> _ask() async {
    sending = true;
    mood = Mood.thinking;
    error = null;
    _n();
    try {
      final r = await _chat.reply(tutor: tutor, topic: topic, history: messages);
      if (r.correction != null && messages.isNotEmpty && messages.last.fromUser) {
        messages[messages.length - 1] = messages.last.withCorrection(r.correction);
      }
      messages.add(ChatMessage(fromUser: false, text: r.reply));
      mood = r.mood;
      sending = false;
      _n();
      if (app.autoSpeak) await _speak(r.reply);
    } catch (e) {
      error = e.toString();
      sending = false;
      mood = Mood.neutral;
      _n();
    }
  }

  Future<void> replay(String text) => _speak(text);

  Future<void> _speak(String text) async {
    mood = Mood.talking;
    _n();
    try {
      await _speech.speak(text, tutor.ttsLocale);
    } catch (_) {}
    mood = Mood.neutral;
    _n();
  }

  Future<void> toggleMic() async {
    if (listening) {
      await _speech.stopListening();
      return;
    }
    await _speech.stopSpeaking();
    final ok = await _speech.init();
    if (!ok) {
      micError = true;
      _n();
      return;
    }
    micError = false;
    listening = true;
    draft = '';
    _n();
    await _speech.listen(
      locale: tutor.sttLocale,
      onResult: (t, _) {
        draft = t;
        _n();
      },
      onEnd: () {
        if (!listening) return;
        listening = false;
        final t = draft;
        draft = '';
        _n();
        if (t.trim().isNotEmpty) send(t);
      },
    );
  }

  Future<String> summary() =>
      _chat.summary(topic: topic, history: messages, lang: app.lang);
}
