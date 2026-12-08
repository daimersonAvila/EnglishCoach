import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/ports.dart';
import '../../domain/translate_usecase.dart';
import '../viewmodels/app_viewmodel.dart';

/// Texto en inglés donde cada palabra se puede traducir:
///  - En computador/web: pasa el cursor por encima y aparece la traducción.
///  - En celular: toca la palabra (se muestra la traducción y se pronuncia).
class WordText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  const WordText(this.text, {super.key, this.style, this.textAlign = TextAlign.start});

  static final RegExp _core = RegExp(r"[A-Za-z][A-Za-z'’-]*");

  @override
  Widget build(BuildContext context) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    final ctx = text.length > 200 ? text.substring(0, 200) : text;
    final alignment = switch (textAlign) {
      TextAlign.center => WrapAlignment.center,
      TextAlign.end || TextAlign.right => WrapAlignment.end,
      _ => WrapAlignment.start,
    };
    return Wrap(
      alignment: alignment,
      children: [for (final t in tokens) _Word(token: t, sentence: ctx, style: style)],
    );
  }
}

class _Word extends StatefulWidget {
  final String token;
  final String sentence;
  final TextStyle? style;
  const _Word({required this.token, required this.sentence, this.style});

  @override
  State<_Word> createState() => _WordState();
}

class _WordState extends State<_Word> {
  final LayerLink _link = LayerLink();
  OverlayEntry? _entry;
  Timer? _hoverTimer;
  Timer? _hideTimer;
  bool _hover = false;
  int _req = 0;

  String? get _word {
    final m = WordText._core.firstMatch(widget.token);
    if (m == null) return null;
    final w = m.group(0)!.replaceAll(RegExp(r"[-'’]+$"), '');
    return w.isEmpty ? null : w;
  }

  void _hide() {
    _req++;
    _hoverTimer?.cancel();
    _hideTimer?.cancel();
    _entry?.remove();
    _entry = null;
  }

  Future<void> _show({bool speak = false}) async {
    final w = _word;
    if (w == null || !mounted) return;
    final overlay = Overlay.of(context);
    final translator = context.read<TranslateUseCase>();
    final app = context.read<AppViewModel>();
    final speech = context.read<SpeechPort>();
    final cs = Theme.of(context).colorScheme;

    _entry?.remove();
    _entry = null;
    final req = ++_req;
    final value = ValueNotifier<String>('…');

    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Align(
          alignment: Alignment.topLeft,
          child: CompositedTransformFollower(
            link: _link,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topCenter,
            followerAnchor: Alignment.bottomCenter,
            offset: const Offset(0, -4),
            child: Material(
              color: cs.inverseSurface,
              elevation: 6,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: ValueListenableBuilder<String>(
                    valueListenable: value,
                    builder: (_, v, __) => Text(
                      v,
                      style: TextStyle(
                        color: cs.onInverseSurface,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    _entry = entry;

    if (speak) {
      try {
        speech.speak(w, 'en-US', speed: app.speed);
      } catch (_) {}
    }

    try {
      final r = await translator.translate(w, context: widget.sentence);
      if (req == _req) value.value = r;
    } catch (e) {
      if (req == _req) {
        final msg = e.toString();
        value.value = msg.length > 70 ? '${msg.substring(0, 70)}…' : msg;
      }
    }
  }

  @override
  void dispose() {
    _req++;
    _hoverTimer?.cancel();
    _hideTimer?.cancel();
    _entry?.remove();
    _entry = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return CompositedTransformTarget(
      link: _link,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) {
          if (mounted) setState(() => _hover = true);
          _hoverTimer?.cancel();
          _hoverTimer = Timer(const Duration(milliseconds: 350), _show);
        },
        onExit: (_) {
          if (mounted) setState(() => _hover = false);
          _hide();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _show(speak: true);
            _hideTimer?.cancel();
            _hideTimer = Timer(const Duration(seconds: 3), _hide);
          },
          child: Container(
            decoration: BoxDecoration(
              color: _hover ? cs.primary.withOpacity(0.15) : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text('${widget.token} ', style: widget.style),
          ),
        ),
      ),
    );
  }
}
