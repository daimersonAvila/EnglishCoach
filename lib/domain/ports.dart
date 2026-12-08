/// PUERTOS (interfaces) del núcleo hexagonal.
/// El dominio solo conoce estas interfaces; los adaptadores las implementan.

class AiTurn {
  final bool user;
  final String text;
  const AiTurn(this.user, this.text);
}

class AiException implements Exception {
  final String message;
  const AiException(this.message);
  @override
  String toString() => message;
}

abstract class AiPort {
  Future<String> generateText({
    required String system,
    required List<AiTurn> turns,
    bool json = false,
  });
}

/// Velocidad de la voz.
enum SpeechSpeed { slow, medium, fast }

abstract class SpeechPort {
  Future<bool> init();
  bool get isListening;
  Future<void> listen({
    required String locale,
    required void Function(String text, bool isFinal) onResult,
    required void Function() onEnd,
  });
  Future<void> stopListening();
  Future<void> speak(String text, String locale, {SpeechSpeed speed = SpeechSpeed.medium});
  Future<void> stopSpeaking();
}

abstract class StoragePort {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}
