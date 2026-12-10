import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../domain/curriculum.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';

/// Estado global: idioma de la interfaz, tema, ajustes y progreso.
class AppViewModel extends ChangeNotifier {
  final StoragePort _storage;
  AppViewModel(this._storage);

  String lang = 'es';
  ThemeMode themeMode = ThemeMode.light;
  String _userKey = '';
  String model = AppConfig.geminiModel;
  bool autoSpeak = true;
  SpeechSpeed speed = SpeechSpeed.medium;

  Set<String> completed = {};
  Cefr unlocked = Cefr.a1;
  Map<String, double> bestScores = {};

  String get userKey => _userKey;
  String get apiKey => _userKey.trim().isNotEmpty ? _userKey.trim() : AppConfig.geminiApiKey;
  bool get hasKey => apiKey.isNotEmpty && apiKey != AppConfig.placeholderKey;
  bool get isDark => themeMode == ThemeMode.dark;

  Future<void> load() async {
    try {
      final s = await _storage.read('settings');
      if (s != null) {
        final j = jsonDecode(s);
        lang = j['lang'] ?? 'es';
        themeMode = (j['dark'] ?? false) ? ThemeMode.dark : ThemeMode.light;
        _userKey = j['key'] ?? '';
        model = j['model'] ?? AppConfig.geminiModel;
        autoSpeak = j['autoSpeak'] ?? true;
        speed = SpeechSpeed.values[((j['speed'] ?? 1) as int).clamp(0, 2)];
      }
      final p = await _storage.read('progress');
      if (p != null) {
        final j = jsonDecode(p);
        completed = Set<String>.from(j['completed'] ?? []);
        if (j['unlockedName'] != null) {
          unlocked = Cefr.values.firstWhere((l) => l.name == j['unlockedName'],
              orElse: () => Cefr.a1);
        } else {
          // Migración: antes del nivel A1 el índice 0 era A2.
          const legacy = [Cefr.a2, Cefr.b1, Cefr.b2, Cefr.c1];
          final i = ((j['unlocked'] ?? 0) as num).toInt();
          unlocked = legacy[i < 0 ? 0 : (i > 3 ? 3 : i)];
        }
        bestScores = Map<String, double>.from(
            (j['scores'] ?? {}).map((k, v) => MapEntry(k, (v as num).toDouble())));
      }
    } catch (_) {}
  }

  Future<void> _saveSettings() => _storage.write(
      'settings',
      jsonEncode({
        'lang': lang,
        'dark': isDark,
        'key': _userKey,
        'model': model,
        'autoSpeak': autoSpeak,
        'speed': speed.index,
      }));

  Future<void> _saveProgress() => _storage.write(
      'progress',
      jsonEncode({
        'completed': completed.toList(),
        'unlockedName': unlocked.name,
        'scores': bestScores,
      }));

  void toggleLang() {
    lang = lang == 'es' ? 'en' : 'es';
    notifyListeners();
    _saveSettings();
  }

  void toggleTheme() {
    themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    _saveSettings();
  }

  void updateSettings({String? key, String? model, bool? autoSpeak}) {
    if (key != null) _userKey = key;
    if (model != null && model.trim().isNotEmpty) this.model = model.trim();
    if (autoSpeak != null) this.autoSpeak = autoSpeak;
    notifyListeners();
    _saveSettings();
  }

  void setSpeed(SpeechSpeed s) {
    speed = s;
    notifyListeners();
    _saveSettings();
  }

  bool isLevelUnlocked(Cefr l) => l.index <= unlocked.index;

  int doneIn(Cefr l) => Curriculum.of(l).where((t) => completed.contains(t.id)).length;

  bool levelComplete(Cefr l) => doneIn(l) == Curriculum.of(l).length;

  void completeTopic(Topic t) {
    if (completed.add(t.id)) {
      notifyListeners();
      _saveProgress();
    }
  }

  /// Registra el resultado del test. Devuelve true si aprobó.
  bool recordTest(Cefr level, double score) {
    final prev = bestScores[level.name] ?? 0;
    if (score > prev) bestScores[level.name] = score;
    final passed = score >= AppConfig.passScore;
    final next = level.next;
    if (passed && next != null && next.index > unlocked.index) unlocked = next;
    notifyListeners();
    _saveProgress();
    return passed;
  }

  Future<void> resetProgress() async {
    completed = {};
    unlocked = Cefr.a1;
    bestScores = {};
    notifyListeners();
    await _saveProgress();
    // Borra también lo que los personajes recuerdan de ti.
    for (final t in Curriculum.tutors) {
      await _storage.write('tutor_memory_${t.id}', '');
    }
  }
}
