/// =====================================================================
///  CONFIGURACIÓN PERSONAL
///  Pega aquí tu API key de Gemini (https://aistudio.google.com/apikey).
///  También puedes cambiarla luego desde Ajustes dentro de la app.
/// =====================================================================
class AppConfig {
  static const String placeholderKey = 'PEGA_AQUI_TU_API_KEY';

  static const String geminiApiKey = placeholderKey;

  /// Modelo de Gemini. Si Google lo renombra, cámbialo aquí o en Ajustes.
  static const String geminiModel = 'gemini-2.5-flash';

  /// Porcentaje mínimo para aprobar el test de nivel y pasar al siguiente.
  static const double passScore = 0.7;

  /// Porcentaje mínimo en los ejercicios para marcar un tema como completado.
  static const double lessonPassScore = 0.6;
}
