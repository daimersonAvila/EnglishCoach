import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/ports.dart';
import '../viewmodels/app_viewmodel.dart';

/// Bocina: lee en voz alta el texto con la velocidad elegida.
class SpeakButton extends StatelessWidget {
  final String text;
  final String locale; // en-US, es-ES...
  final IconData icon;
  final double size;
  const SpeakButton({
    super.key,
    required this.text,
    this.locale = 'en-US',
    this.icon = Icons.volume_up,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      iconSize: size,
      icon: Icon(icon),
      onPressed: () {
        final speed = context.read<AppViewModel>().speed;
        context.read<SpeechPort>().speak(text, locale, speed: speed);
      },
    );
  }
}

/// Menú de velocidad de la voz: Lento / Medio / Rápido.
class SpeedMenuButton extends StatelessWidget {
  const SpeedMenuButton({super.key});

  String _label(SpeechSpeed s, String lang) => S.t(
      switch (s) {
        SpeechSpeed.slow => 'speed_slow',
        SpeechSpeed.medium => 'speed_medium',
        SpeechSpeed.fast => 'speed_fast',
      },
      lang);

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final lang = app.lang;
    return PopupMenuButton<SpeechSpeed>(
      tooltip: S.t('speed', lang),
      onSelected: app.setSpeed,
      itemBuilder: (_) => [
        for (final s in SpeechSpeed.values)
          CheckedPopupMenuItem(
            value: s,
            checked: s == app.speed,
            child: Text(_label(s, lang)),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.speed),
          const SizedBox(width: 4),
          Text(_label(app.speed, lang)),
        ]),
      ),
    );
  }
}
