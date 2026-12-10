import 'dart:convert';

import 'package:flutter/material.dart';

import '../../domain/mascot_usecase.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/screen_translate_usecase.dart';
import 'app_viewmodel.dart';

enum MascotLang { both, es, en }

class MascotMessage {
  final bool user;
  final String text; // mensaje del usuario
  final String es; // respuesta de la mascota
  final String en;
  final bool local; // mensaje local, no se envía a la IA
  final List<ScreenPair>? pairs; // traducción de pantalla (resultado)
  final bool loading; // traducción de pantalla en curso
  final String target; // 'es' o 'en' (para traducción de pantalla)

  const MascotMessage.user(this.text)
      : user = true,
        es = '',
        en = '',
        local = false,
        pairs = null,
        loading = false,
        target = 'es';

  const MascotMessage.bot(this.es, this.en, {this.local = false})
      : user = false,
        text = '',
        pairs = null,
        loading = false,
        target = 'es';

  const MascotMessage.screen({this.pairs, this.loading = false, this.target = 'es'})
      : user = false,
        text = '',
        es = '',
        en = '',
        local = true;
}

/// Estado de la mascota Lingo (global: vive encima de todas las pantallas).
class MascotViewModel extends ChangeNotifier {
  final MascotUseCase _uc;
  final ScreenTranslateUseCase _screenUc;
  final SpeechPort _speech;
  final AppViewModel app;
  MascotViewModel(this._uc, this._screenUc, this._speech, this.app);

  /// Lo asigna MascotHost: devuelve los textos visibles de la pantalla actual.
  List<String> Function()? screenReader;

  final List<MascotMessage> messages = [];
  bool open = false;
  bool sending = false;
  bool listening = false;
  String draft = '';
  String? error;
  MascotLang mode = MascotLang.both;
  Offset? pos; // posición de la mascota (arrastrable)
  bool _lastWasScreen = false;
  bool _disposed = false;

  void _n() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void move(Offset p) {
    pos = p;
    _n();
  }

  void setMode(MascotLang m) {
    mode = m;
    _n();
  }

  void _greetIfEmpty() {
    if (messages.isEmpty) {
      messages.add(const MascotMessage.bot(
        '¡Hola! Soy Lingo 🦜 Pregúntame lo que quieras sobre inglés: significados, gramática, cómo decir algo o envíame una frase para corregirla. También puedo traducir toda la pantalla. Te respondo en español y en inglés.',
        "Hi! I'm Lingo 🦜 Ask me anything about English: meanings, grammar, how to say something, or send me a sentence to correct. I can also translate the whole screen. I answer in Spanish and English.",
        local: true,
      ));
    }
  }

  void toggle() {
    open = !open;
    if (open) _greetIfEmpty();
    if (!open) {
      _speech.stopSpeaking();
      if (listening) {
        listening = false;
        _speech.stopListening();
      }
    }
    _n();
  }

  void clear() {
    messages.clear();
    error = null;
    sending = false;
    messages.add(const MascotMessage.bot(
      '¡Listo, empecemos de nuevo! ¿Qué quieres saber?',
      'All set, let us start again! What do you want to know?',
      local: true,
    ));
    _n();
  }

  // ---------------- Traducir pantalla ----------------
  Future<void> translateScreen() async {
    if (sending) return;
    // Se leen los textos ANTES de abrir el panel.
    final texts = screenReader?.call() ?? const <String>[];
    open = true;
    _greetIfEmpty();
    _lastWasScreen = true;
    error = null;

    if (texts.isEmpty) {
      messages.add(const MascotMessage.bot(
        'No encontré texto para traducir en esta pantalla.',
        'I could not find any text to translate on this screen.',
        local: true,
      ));
      _n();
      return;
    }

    final target = app.lang;
    final placeholder = MascotMessage.screen(loading: true, target: target);
    messages.add(placeholder);
    sending = true;
    _n();
    try {
      final all = await _screenUc.translate(texts, target: target);
      final changed = all
          .where((p) => p.translated.trim().toLowerCase() != p.original.trim().toLowerCase())
          .toList();
      final i = messages.indexOf(placeholder);
      final done = MascotMessage.screen(pairs: changed, target: target);
      if (i >= 0) {
        messages[i] = done;
      } else {
        messages.add(done);
      }
    } catch (e) {
      messages.remove(placeholder);
      error = e.toString();
    }
    sending = false;
    _n();
  }

  // ---------------- Chat ----------------
  Future<void> send(String text) async {
    text = text.trim();
    if (text.isEmpty || sending) return;
    if (listening) {
      listening = false;
      await _speech.stopListening();
    }
    await _speech.stopSpeaking();
    messages.add(MascotMessage.user(text));
    _lastWasScreen = false;
    await _ask();
  }

  Future<void> retry() => _lastWasScreen ? translateScreen() : _ask();

  Future<void> _ask() async {
    error = null;
    sending = true;
    _n();
    try {
      final hist = messages.where((m) => !m.local).toList();
      final recent = hist.length > 12 ? hist.sublist(hist.length - 12) : hist;
      final first = recent.indexWhere((m) => m.user);
      final turns = <AiTurn>[];
      if (first >= 0) {
        for (final m in recent.sublist(first)) {
          if (m.user) {
            if (turns.isNotEmpty && turns.last.user) {
              final prev = turns.removeLast();
              turns.add(AiTurn(true, '${prev.text}\n${m.text}'));
            } else {
              turns.add(AiTurn(true, m.text));
            }
          } else {
            turns.add(AiTurn(false, jsonEncode({'es': m.es, 'en': m.en})));
          }
        }
      }
      final r = await _uc.ask(turns, level: app.unlocked.label);
      messages.add(MascotMessage.bot(r.es, r.en));
    } catch (e) {
      error = e.toString();
    }
    sending = false;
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
      error = app.lang == 'es'
          ? 'No se pudo usar el micrófono. Revisa los permisos.'
          : 'Could not use the microphone. Check permissions.';
      _n();
      return;
    }
    error = null;
    listening = true;
    draft = '';
    _n();
    await _speech.listen(
      locale: app.lang == 'es' ? 'es_ES' : 'en_US',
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
}
