import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/memory_models.dart';
import '../../domain/memory_usecase.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/usecases.dart';
import 'app_viewmodel.dart';

enum CallState { ringing, connected, ended }

/// Llamada de práctica con el tutor: suena, contesta, habla, te escucha y cuelga.
class ChatViewModel extends ChangeNotifier {
  final ChatUseCase _chat;
  final MemoryUseCase _memory;
  final SpeechPort _speech;
  final AppViewModel app;
  final Tutor tutor;
  final Topic topic;
  ChatViewModel(this._chat, this._memory, this._speech, this.app, this.tutor, this.topic);

  TutorMemory? _mem; // lo que el personaje recuerda de llamadas anteriores
  Future<CallProgress?>? _finishFuture;

  final List<ChatMessage> messages = [];
  CallState callState = CallState.ringing;
  Duration elapsed = Duration.zero;
  bool autoListen = true; // manos libres: escucha sola cuando el tutor termina
  bool sending = false;
  bool listening = false;
  String draft = '';
  Mood mood = Mood.neutral;
  String? error;
  bool micError = false;
  Timer? _timer;
  bool _disposed = false;

  void _n() {
    if (!_disposed) notifyListeners();
  }

  /// Guarda la memoria de la llamada (una sola vez, aunque se llame varias veces).
  Future<CallProgress?> finish() => _finishFuture ??= _doFinish();

  Future<CallProgress?> _doFinish() async {
    try {
      final mem = _mem ?? await _memory.load(tutor.id);
      return await _memory.updateAfterCall(
          tutor: tutor, topic: topic, history: List.of(messages), previous: mem);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    finish(); // si sales sin colgar, igual se guarda lo hablado
    _disposed = true;
    _timer?.cancel();
    _speech.stopSpeaking();
    _speech.stopListening();
    super.dispose();
  }

  /// Inicia la llamada: "llamando..." y luego el tutor contesta.
  Future<void> start() async {
    // Mientras "suena", se carga lo que el personaje recuerda de ti.
    final loading = _memory.load(tutor.id).then((m) => _mem = m);
    await Future.delayed(const Duration(milliseconds: 2800));
    await loading;
    if (_disposed || callState == CallState.ended) return;
    callState = CallState.connected;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsed += const Duration(seconds: 1);
      _n();
    });
    _n();
    await _ask();
  }

  Future<void> hangUp() async {
    finish(); // guarda la memoria de esta llamada
    callState = CallState.ended;
    _timer?.cancel();
    listening = false;
    mood = Mood.neutral;
    _n();
    await _speech.stopSpeaking();
    await _speech.stopListening();
  }

  void toggleAutoListen() {
    autoListen = !autoListen;
    _n();
  }

  Future<void> retry() => _ask();

  Future<void> send(String text) async {
    text = text.trim();
    if (text.isEmpty || sending || callState != CallState.connected) return;
    if (listening) {
      listening = false;
      await _speech.stopListening();
    }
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
      final r = await _chat.reply(tutor: tutor, topic: topic, history: messages, memory: _mem);
      if (callState != CallState.connected) return;
      if (r.correction != null && messages.isNotEmpty && messages.last.fromUser) {
        messages[messages.length - 1] = messages.last.withCorrection(r.correction);
      }
      messages.add(ChatMessage(fromUser: false, text: r.reply));
      mood = r.mood;
      sending = false;
      _n();
      await _speak(r.reply);
      if (autoListen && callState == CallState.connected && !_disposed && !sending && !listening) {
        toggleMic();
      }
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
      await _speech.speak(text, tutor.ttsLocale, speed: app.speed);
    } catch (_) {}
    if (callState == CallState.connected) mood = Mood.neutral;
    _n();
  }

  Future<void> toggleMic() async {
    if (callState != CallState.connected) return;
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
