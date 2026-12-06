import 'package:flutter/material.dart';

import '../../domain/models.dart';

/// Muestra la imagen del personaje según su estado de ánimo.
/// Si falta la imagen del ánimo, usa la neutral; si falta todo, una inicial.
class TutorAvatar extends StatelessWidget {
  final Tutor tutor;
  final Mood mood;
  final double size;
  const TutorAvatar({super.key, required this.tutor, this.mood = Mood.neutral, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget fallback() => CircleAvatar(
          radius: size / 2,
          backgroundColor: cs.primaryContainer,
          child: Text(tutor.name.substring(0, 1),
              style: TextStyle(fontSize: size / 2, color: cs.onPrimaryContainer)),
        );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
            color: mood == Mood.talking ? cs.primary : Colors.transparent, width: 3),
      ),
      child: ClipOval(
        child: Image.asset(
          tutor.image(mood),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            tutor.image(Mood.neutral),
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback(),
          ),
        ),
      ),
    );
  }
}
