import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../domain/ports.dart';

/// Adaptador de voz: reconocimiento (STT) y síntesis (TTS) nativos del teléfono.
class SpeechAdapter implements SpeechPort {
  final stt.SpeechToText _stt = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  void Function()? _onEnd;

  @override
  Future<bool> init() async {
    if (_ready) return true;
    _ready = await _stt.initialize(
      onError: (_) => _onEnd?.call(),
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') _onEnd?.call();
      },
    );
    await _tts.awaitSpeakCompletion(true);
    await _tts.setSpeechRate(0.45);
    return _ready;
  }

  @override
  bool get isListening => _stt.isListening;

  @override
  Future<void> listen({
    required String locale,
    required void Function(String text, bool isFinal) onResult,
    required void Function() onEnd,
  }) async {
    _onEnd = onEnd;
    await _stt.listen(
      localeId: locale,
      onResult: (r) => onResult(r.recognizedWords, r.finalResult),
    );
  }

  @override
  Future<void> stopListening() async {
    await _stt.stop();
  }

  @override
  Future<void> speak(String text, String locale) async {
    await _tts.setLanguage(locale);
    await _tts.speak(text);
  }

  @override
  Future<void> stopSpeaking() async {
    await _tts.stop();
  }
}
