import 'package:flutter/material.dart';

import '../../domain/models.dart';
import 'speak_widgets.dart';
import 'word_text.dart';

/// Pregunta de opción múltiple reutilizable (lecciones y test).
class QuestionView extends StatelessWidget {
  final Question question;
  final int? selected;
  final bool revealed; // muestra correcto/incorrecto
  final ValueChanged<int> onSelect;
  const QuestionView({
    super.key,
    required this.question,
    required this.selected,
    required this.revealed,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: WordText(question.question, style: Theme.of(context).textTheme.titleMedium)),
          SpeakButton(text: question.question),
        ]),
        const SizedBox(height: 12),
        for (var i = 0; i < question.options.length; i++)
          Builder(builder: (_) {
            Color? bg;
            Color? border;
            if (revealed) {
              if (i == question.answer) {
                bg = Colors.green.withOpacity(0.18);
                border = Colors.green;
              } else if (i == selected) {
                bg = Colors.red.withOpacity(0.18);
                border = Colors.red;
              }
            } else if (i == selected) {
              bg = cs.primaryContainer;
              border = cs.primary;
            }
            return Card(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: border ?? cs.outlineVariant),
              ),
              child: ListTile(
                title: Text(question.options[i]),
                leading: CircleAvatar(
                  radius: 14,
                  child: Text(String.fromCharCode(65 + i)),
                ),
                trailing: SpeakButton(text: question.options[i], size: 20),
                onTap: revealed ? null : () => onSelect(i),
              ),
            );
          }),
      ],
    );
  }
}

class LoadingView extends StatelessWidget {
  final String text;
  const LoadingView(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(text, textAlign: TextAlign.center),
          ),
        ]),
      );
}

class ErrorView extends StatelessWidget {
  final String message;
  final String retryLabel;
  final VoidCallback onRetry;
  const ErrorView({super.key, required this.message, required this.retryLabel, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(retryLabel)),
          ]),
        ),
      );
}
