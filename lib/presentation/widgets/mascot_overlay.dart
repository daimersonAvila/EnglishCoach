import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/mascot_viewmodel.dart';
import 'screen_reader.dart';
import 'speak_widgets.dart';
import 'word_text.dart';

/// Envuelve toda la app: pone la mascota Lingo flotando encima de cualquier pantalla.
/// Se usa en MaterialApp(builder: ...). Crea su propio Overlay para que los
/// campos de texto y los globos de traducción funcionen dentro del panel.
class MascotHost extends StatefulWidget {
  final Widget child;
  const MascotHost({super.key, required this.child});

  @override
  State<MascotHost> createState() => _MascotHostState();
}

class _MascotHostState extends State<MascotHost> {
  // Marca la zona "pantalla de la app" para poder leer sus textos visibles.
  final GlobalKey _screenKey = GlobalKey();

  late final OverlayEntry _entry = OverlayEntry(
    builder: (_) => Stack(
      children: [
        Positioned.fill(child: KeyedSubtree(key: _screenKey, child: widget.child)),
        const MascotLayer(),
      ],
    ),
  );

  @override
  void initState() {
    super.initState();
    context.read<MascotViewModel>().screenReader =
        () => readScreenTexts(_screenKey.currentContext);
  }

  @override
  void didUpdateWidget(covariant MascotHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}

double _clampD(double v, double lo, double hi) {
  if (hi < lo) return lo;
  return v < lo ? lo : (v > hi ? hi : v);
}

/// Cara de la mascota: usa assets/images/characters/lingo_neutral.png
/// (y lingo_thinking.png). Si no existen, dibuja un loro con emoji.
class MascotFace extends StatelessWidget {
  final double size;
  final bool thinking;
  const MascotFace({super.key, required this.size, this.thinking = false});

  static const _dir = 'assets/images/characters/';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget fallback() => Center(child: Text('🦜', style: TextStyle(fontSize: size * 0.55)));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: cs.primaryContainer,
        border: Border.all(color: cs.primary, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: ClipOval(
        child: Image.asset(
          '$_dir${thinking ? 'lingo_thinking' : 'lingo_neutral'}.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => thinking
              ? Image.asset('${_dir}lingo_neutral.png',
                  fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback())
              : fallback(),
        ),
      ),
    );
  }
}

class MascotLayer extends StatefulWidget {
  const MascotLayer({super.key});
  @override
  State<MascotLayer> createState() => _MascotLayerState();
}

class _MascotLayerState extends State<MascotLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat(reverse: true);
  Timer? _hintTimer;
  bool _hint = true;

  @override
  void initState() {
    super.initState();
    _hintTimer = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _hint = false);
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MascotViewModel>();
    final lang = context.watch<AppViewModel>().lang;
    final media = MediaQuery.of(context);
    final size = media.size;
    const d = 64.0;
    const fullW = d + 8 + 44; // mascota + botón de traducir

    if (vm.open) {
      final avail = size.height - media.viewInsets.bottom - media.padding.top - 16;
      final h = avail < 320 ? avail : (avail * 0.85 > 580 ? 580.0 : avail * 0.85);
      final w = size.width - 16 > 440 ? 440.0 : size.width - 16;
      return Stack(children: [
        Positioned(
          left: 8,
          bottom: 8 + media.viewInsets.bottom,
          width: w,
          height: h,
          child: const _MascotPanel(),
        ),
      ]);
    }

    final def = Offset(12, size.height - d - 12 - media.padding.bottom);
    final p = vm.pos ?? def;
    final x = _clampD(p.dx, 0, size.width - fullW);
    final y = _clampD(p.dy, media.padding.top, size.height - d);

    return Stack(children: [
      Positioned(
        left: x,
        top: y,
        child: Material(
          type: MaterialType.transparency,
          child: GestureDetector(
            onTap: vm.toggle,
            onPanStart: (_) {
              if (_hint) setState(() => _hint = false);
            },
            onPanUpdate: (u) => vm.move(Offset(
              _clampD(x + u.delta.dx, 0, size.width - fullW),
              _clampD(y + u.delta.dy, media.padding.top, size.height - d),
            )),
            child: AnimatedBuilder(
              animation: _bob,
              builder: (_, child) =>
                  Transform.translate(offset: Offset(0, -5 * _bob.value), child: child),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_hint)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.inverseSurface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        lang == 'es' ? '¡Pregúntame! 💬' : 'Ask me! 💬',
                        style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(context).colorScheme.onInverseSurface),
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const MascotFace(size: d),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: lang == 'es' ? 'Traducir pantalla' : 'Translate screen',
                        child: Material(
                          color: Theme.of(context).colorScheme.secondaryContainer,
                          shape: const CircleBorder(),
                          elevation: 4,
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: vm.translateScreen,
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Icon(Icons.g_translate,
                                  size: 24,
                                  color: Theme.of(context).colorScheme.onSecondaryContainer),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _MascotPanel extends StatefulWidget {
  const _MascotPanel();
  @override
  State<_MascotPanel> createState() => _MascotPanelState();
}

class _MascotPanelState extends State<_MascotPanel> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  static const _suggestions = [
    "¿Cuál es la diferencia entre 'do' y 'make'?",
    "How do I say 'tengo hambre'?",
    'Corrige: I am agree with you',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 160,
            duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _submit(MascotViewModel vm) {
    final t = _ctrl.text;
    _ctrl.clear();
    vm.send(t);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MascotViewModel>();
    final lang = context.watch<AppViewModel>().lang;
    final cs = Theme.of(context).colorScheme;
    String t(String es, String en) => lang == 'es' ? es : en;
    _toEnd();

    return Material(
      elevation: 12,
      color: cs.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Cabecera
          Container(
            color: cs.primaryContainer,
            padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
            child: Row(children: [
              MascotFace(size: 40, thinking: vm.sending),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Lingo',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: cs.onPrimaryContainer)),
                  Text(
                    vm.sending
                        ? t('Pensando...', 'Thinking...')
                        : t('Tu mascota de inglés', 'Your English pet'),
                    style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer),
                  ),
                ]),
              ),
              PopupMenuButton<MascotLang>(
                tooltip: t('Idioma de respuesta', 'Answer language'),
                icon: Icon(Icons.language, color: cs.onPrimaryContainer),
                onSelected: vm.setMode,
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                      value: MascotLang.both,
                      checked: vm.mode == MascotLang.both,
                      child: const Text('ES + EN')),
                  CheckedPopupMenuItem(
                      value: MascotLang.es,
                      checked: vm.mode == MascotLang.es,
                      child: Text(t('Solo español', 'Spanish only'))),
                  CheckedPopupMenuItem(
                      value: MascotLang.en,
                      checked: vm.mode == MascotLang.en,
                      child: Text(t('Solo inglés', 'English only'))),
                ],
              ),
              IconButton(
                tooltip: t('Traducir pantalla', 'Translate screen'),
                icon: Icon(Icons.g_translate, color: cs.onPrimaryContainer),
                onPressed: vm.sending ? null : vm.translateScreen,
              ),
              IconButton(
                tooltip: t('Nueva conversación', 'New chat'),
                icon: Icon(Icons.delete_sweep_outlined, color: cs.onPrimaryContainer),
                onPressed: vm.clear,
              ),
              IconButton(
                tooltip: t('Cerrar', 'Close'),
                icon: Icon(Icons.close, color: cs.onPrimaryContainer),
                onPressed: vm.toggle,
              ),
            ]),
          ),
          // Mensajes
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              children: [
                for (final m in vm.messages)
                  m.user
                      ? _user(m, cs)
                      : (m.loading || m.pairs != null)
                          ? _screen(m, cs, t)
                          : _bot(m, vm.mode, cs),
                if (vm.messages.length == 1 && !vm.sending)
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final s in _suggestions)
                      ActionChip(label: Text(s, style: const TextStyle(fontSize: 12)), onPressed: () => vm.send(s)),
                  ]),
                if (vm.sending)
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SizedBox(
                          width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  ),
                if (vm.error != null)
                  Card(
                    color: cs.errorContainer,
                    child: ListTile(
                      dense: true,
                      title: Text(vm.error!, style: TextStyle(color: cs.onErrorContainer)),
                      trailing: TextButton(onPressed: vm.retry, child: Text(t('Reintentar', 'Retry'))),
                    ),
                  ),
              ],
            ),
          ),
          if (vm.listening)
            Container(
              width: double.infinity,
              color: cs.primaryContainer,
              padding: const EdgeInsets.all(8),
              child: Text(
                vm.draft.isEmpty ? t('Te escucho...', 'Listening...') : '"${vm.draft}"',
                style: TextStyle(color: cs.onPrimaryContainer),
              ),
            ),
          // Entrada
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
            child: Row(children: [
              IconButton.filledTonal(
                icon: Icon(vm.listening ? Icons.stop : Icons.mic),
                onPressed: vm.sending ? null : vm.toggleMic,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _submit(vm),
                  decoration: InputDecoration(
                    hintText: t('Pregunta en español o inglés...', 'Ask in Spanish or English...'),
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                icon: const Icon(Icons.send),
                onPressed: vm.sending ? null : () => _submit(vm),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  /// Resultado de "Traducir pantalla": cada texto original con su traducción.
  Widget _screen(MascotMessage m, ColorScheme cs, String Function(String, String) t) {
    final toEs = m.target == 'es';
    Widget body;
    if (m.loading) {
      body = Row(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        const SizedBox(width: 10),
        Text(t('Traduciendo la pantalla...', 'Translating the screen...')),
      ]);
    } else if (m.pairs!.isEmpty) {
      body = Text(toEs
          ? t('Todo en esta pantalla ya está en español.', 'Everything on this screen is already in Spanish.')
          : t('Todo en esta pantalla ya está en inglés.', 'Everything on this screen is already in English.'));
    } else {
      body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < m.pairs!.length; i++) ...[
            if (i > 0) const Divider(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(m.pairs![i].original,
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(m.pairs![i].translated,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              // La bocina lee la parte que está en inglés.
              SpeakButton(
                text: toEs ? m.pairs![i].original : m.pairs![i].translated,
                locale: 'en-US',
                size: 20,
              ),
            ]),
          ],
        ],
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        constraints: const BoxConstraints(maxWidth: 400),
        decoration: BoxDecoration(
          color: cs.secondaryContainer.withOpacity(0.55),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.secondary.withOpacity(0.4)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.g_translate, size: 16, color: cs.secondary),
              const SizedBox(width: 6),
              Text(
                t('Traducción de la pantalla', 'Screen translation'),
                style: TextStyle(fontWeight: FontWeight.bold, color: cs.secondary),
              ),
            ]),
            const SizedBox(height: 8),
            body,
          ],
        ),
      ),
    );
  }

  Widget _user(MascotMessage m, ColorScheme cs) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          constraints: const BoxConstraints(maxWidth: 340),
          decoration: BoxDecoration(
            color: cs.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(m.text, style: TextStyle(color: cs.onPrimary)),
        ),
      );

  Widget _bot(MascotMessage m, MascotLang mode, ColorScheme cs) {
    final showEs = mode != MascotLang.en;
    final showEn = mode != MascotLang.es;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showEs) _row('ES', Text(m.es), m.es, 'es-ES', cs),
            if (showEs && showEn) const Divider(height: 12),
            if (showEn) _row('EN', WordText(m.en), m.en, 'en-US', cs),
          ],
        ),
      ),
    );
  }

  Widget _row(String tag, Widget content, String speak, String locale, ColorScheme cs) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        margin: const EdgeInsets.only(top: 2),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: cs.primary.withOpacity(0.15),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(tag,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: cs.primary)),
      ),
      const SizedBox(width: 8),
      Expanded(child: content),
      SpeakButton(text: speak, locale: locale, size: 20),
    ]);
  }
}
