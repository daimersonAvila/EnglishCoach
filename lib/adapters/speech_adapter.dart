import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../domain/ports.dart';

/// Adaptador de voz: reconocimiento (STT) y síntesis (TTS) del dispositivo.
///
/// Mejoras para que la voz no se corte:
///  - La velocidad se ajusta por plataforma (en web 1.0 = normal; en Android 0.5 = normal).
///  - El texto se divide en frases y se lee una por una (el navegador corta
///    los textos largos).
///  - Se elige explícitamente la mejor voz instalada para el idioma (Natural/Online/Google).
///  - El TTS se inicializa siempre antes de hablar.
class SpeechAdapter implements SpeechPort {
  // Ajusta estas velocidades si quieres hablar más lento o más rápido.
  static const double _webRate = 0.9;
  static const double _mobileRate = 0.45;

  final stt.SpeechToText _stt = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _sttReady = false;
  bool _ttsReady = false;
  void Function()? _onEnd;
  int _speakId = 0;
  final Map<String, Map<String, String>?> _voices = {};

  // ---------------- STT ----------------
  @override
  Future<bool> init() async {
    if (_sttReady) return true;
    _sttReady = await _stt.initialize(
      onError: (_) => _onEnd?.call(),
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') _onEnd?.call();
      },
    );
    return _sttReady;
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

  // ---------------- TTS ----------------
  Future<void> _initTts() async {
    if (_ttsReady) return;
    _ttsReady = true;
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}
    try {
      await _tts.setSpeechRate(kIsWeb ? _webRate : _mobileRate);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (_) {}
  }

  Future<void> _pickVoice(String locale) async {
    if (!_voices.containsKey(locale)) {
      Map<String, String>? best;
      try {
        final list = await _tts.getVoices;
        var top = -1;
        for (final v in (list as List? ?? const [])) {
          final m = Map<String, dynamic>.from(v as Map);
          final loc = '${m['locale']}'.replaceAll('_', '-').toLowerCase();
          if (loc != locale.toLowerCase()) continue;
          final name = '${m['name']}'.toLowerCase();
          var score = 0;
          if (name.contains('natural')) score += 4;
          if (name.contains('online')) score += 3;
          if (name.contains('google')) score += 2;
          if (score > top) {
            top = score;
            best = {'name': '${m['name']}', 'locale': '${m['locale']}'};
          }
        }
      } catch (_) {}
      _voices[locale] = best;
    }
    final v = _voices[locale];
    if (v != null) {
      try {
        await _tts.setVoice(v);
      } catch (_) {}
    }
  }

  String _clean(String t) => t
      .replaceAll(RegExp(r'[*_#`~]'), '')
      .replaceAll(RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true), '')
      .trim();

  List<String> _chunks(String text) {
    final parts = _clean(text).split(RegExp(r'(?<=[.!?])\s+'));
    final out = <String>[];
    var buf = '';
    for (final p in parts) {
      buf = buf.isEmpty ? p : '$buf $p';
      if (buf.length >= 40) {
        out.add(buf);
        buf = '';
      }
    }
    if (buf.trim().isNotEmpty) out.add(buf);
    return out.where((e) => e.trim().isNotEmpty).toList();
  }

  double _rate(SpeechSpeed s) {
    final base = kIsWeb ? _webRate : _mobileRate;
    final factor = switch (s) {
      SpeechSpeed.slow => 0.65,
      SpeechSpeed.medium => 1.0,
      SpeechSpeed.fast => 1.3,
    };
    final r = base * factor;
    return kIsWeb ? r : r.clamp(0.1, 1.0).toDouble();
  }

  @override
  Future<void> speak(String text, String locale,
      {SpeechSpeed speed = SpeechSpeed.medium}) async {
    await _initTts();
    try {
      await _tts.setSpeechRate(_rate(speed));
    } catch (_) {}
    final id = ++_speakId;
    await _tts.stop();
    await _tts.setLanguage(locale);
    await _pickVoice(locale);
    for (final chunk in _chunks(text)) {
      if (id != _speakId) return; // otro audio empezó o se pidió parar
      await _tts.speak(chunk).timeout(const Duration(seconds: 40), onTimeout: () => null);
    }
  }

  @override
  Future<void> stopSpeaking() async {
    _speakId++;
    await _tts.stop();
  }
}
