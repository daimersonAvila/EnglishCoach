/// Tarjeta de vocabulario con su imagen (emoji) y estado de repaso espaciado.
class VocabCard {
  final String topicId;
  final String word;
  final String meaning; // español
  final String example; // inglés
  final String emoji; // imagen
  int box; // caja de Leitner 0..4
  int due; // milisegundos: cuándo toca repasar

  VocabCard({
    required this.topicId,
    required this.word,
    required this.meaning,
    required this.example,
    required this.emoji,
    this.box = 0,
    this.due = 0,
  });

  String get key => '$topicId|$word';
}
