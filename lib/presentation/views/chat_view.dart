import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/memory_usecase.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/usecases.dart';
import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../widgets/speak_widgets.dart';
import '../widgets/word_text.dart';
import '../widgets/tutor_avatar.dart';

/// Pantalla de llamada con el tutor.
class ChatView extends StatelessWidget {
  final Tutor tutor;
  final Topic topic;
  const ChatView({super.key, required this.tutor, required this.topic});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ChatViewModel(c.read<UseCases>().chat, c.read<MemoryUseCase>(),
          c.read<SpeechPort>(), c.read<AppViewModel>(), tutor, topic)
        ..start(),
      child: _CallBody(tutor: tutor, topic: topic),
    );
  }
}

class _CallBody extends StatefulWidget {
  final Tutor tutor;
  final Topic topic;
  const _CallBody({required this.tutor, required this.topic});
  @override
  State<_CallBody> createState() => _CallBodyState();
}

class _CallBodyState extends State<_CallBody> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _hangUp(ChatViewModel vm, String lang) async {
    await vm.hangUp();
    if (!mounted) return;
    if (vm.messages.length >= 2) await _summary(vm, lang);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _summary(ChatViewModel vm, String lang) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    String text;
    try {
      text = await vm.summary();
    } catch (e) {
      text = e.toString();
    }
    // Progreso guardado: llamadas y nivel de conversación con este personaje.
    try {
      final p = await vm.finish();
      if (p != null) {
        final es = lang == 'es';
        text += '\n\n📈 ${es ? 'Nivel de conversación' : 'Conversation level'}: '
            '${p.stageBefore} → ${p.stageAfter} / 10'
            '\n📞 ${es ? 'Llamadas con' : 'Calls with'} ${widget.tutor.name}: ${p.calls}';
        if (p.stageAfter > p.stageBefore) {
          text += es ? '\n¡Subiste de nivel! 🎉' : '\nYou levelled up! 🎉';
        }
      }
    } catch (_) {}
    if (!mounted) return;
    Navigator.pop(context); // cierra el loading
    await showDialog(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(S.t('summary', lang)),
        content: SingleChildScrollView(child: Text(text)),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(S.t('close', lang)))],
      ),
    );
  }

  void _typeSheet(ChatViewModel vm, String lang) {
    final ctrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(c).viewInsets.bottom),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: S.t('type_msg', lang),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onSubmitted: (t) {
                vm.send(t);
                Navigator.pop(c);
              },
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            icon: const Icon(Icons.send),
            onPressed: () {
              vm.send(ctrl.text);
              Navigator.pop(c);
            },
          ),
        ]),
      ),
    );
  }

  void _transcriptSheet(ChatViewModel vm, String lang) {
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => SizedBox(
        height: MediaQuery.of(c).size.height * 0.7,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(S.t('transcript', lang), style: Theme.of(c).textTheme.titleLarge),
            const SizedBox(height: 8),
            for (final m in vm.messages)
              Column(
                crossAxisAlignment: m.fromUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(c).size.width * 0.8),
                    decoration: BoxDecoration(
                      color: m.fromUser ? cs.primary : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Flexible(
                        child: m.fromUser
                            ? Text(m.text, style: TextStyle(color: cs.onPrimary))
                            : WordText(m.text, style: TextStyle(color: cs.onSurface)),
                      ),
                      SpeakButton(text: m.text, size: 18),
                    ]),
                  ),
                  if (m.correction != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(12)),
                      child: Text('${S.t('correction', lang)}: ${m.correction}',
                          style: TextStyle(color: cs.onTertiaryContainer, fontSize: 13)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();
    final lang = context.watch<AppViewModel>().lang;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final ringing = vm.callState == CallState.ringing;
    final ended = vm.callState == CallState.ended;
    final talking = vm.mood == Mood.talking;
    final active = ringing || (!ended && (talking || vm.listening));

    String status;
    if (ringing) {
      status = S.t('calling', lang);
    } else if (ended) {
      status = S.t('call_ended', lang);
    } else if (vm.listening) {
      status = S.t('listening_status', lang);
    } else if (vm.sending) {
      status = S.t('thinking', lang);
    } else if (talking) {
      status = S.t('speaking', lang);
    } else {
      status = S.t('in_call', lang);
    }

    final tutorMsgs = vm.messages.where((m) => !m.fromUser).toList();
    final userMsgs = vm.messages.where((m) => m.fromUser).toList();
    final lastTutor = tutorMsgs.isEmpty ? null : tutorMsgs.last;
    final lastUser = userMsgs.isEmpty ? null : userMsgs.last;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.primary.withOpacity(0.30), cs.surface],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Row(children: [
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down),
                  onPressed: () => Navigator.pop(context),
                ),
                const Spacer(),
                const SpeedMenuButton(),
              ]),
              Text(widget.tutor.name, style: tt.headlineMedium),
              Text(widget.tutor.role(lang), style: tt.bodyMedium),
              const SizedBox(height: 6),
              Text(
                ringing || ended && vm.elapsed == Duration.zero
                    ? status
                    : '$status · ${_fmt(vm.elapsed)}',
                style: tt.titleMedium?.copyWith(color: cs.primary),
              ),
              const SizedBox(height: 16),
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, __) {
                  final v = active ? _pulse.value : 0.0;
                  return Stack(alignment: Alignment.center, children: [
                    Container(
                      width: 170 + 40 * v,
                      height: 170 + 40 * v,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cs.primary.withOpacity(active ? 0.10 + 0.15 * v : 0),
                      ),
                    ),
                    TutorAvatar(
                        tutor: widget.tutor,
                        mood: ringing ? Mood.neutral : vm.mood,
                        size: 140),
                  ]);
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Column(children: [
                    if (lastTutor != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: WordText(lastTutor.text, style: tt.bodyLarge)),
                          SpeakButton(text: lastTutor.text),
                        ]),
                      ),
                    if (vm.listening)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          vm.draft.isEmpty ? S.t('listening', lang) : '"${vm.draft}"',
                          style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else if (lastUser != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text('${S.t('you_said', lang)}: ${lastUser.text}',
                            style: tt.bodyMedium, textAlign: TextAlign.center),
                      ),
                      if (lastUser.correction != null)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: cs.tertiaryContainer,
                              borderRadius: BorderRadius.circular(12)),
                          child: Text('${S.t('correction', lang)}: ${lastUser.correction}',
                              style: TextStyle(color: cs.onTertiaryContainer, fontSize: 13)),
                        ),
                    ],
                    if (vm.error != null)
                      Card(
                        color: cs.errorContainer,
                        child: ListTile(
                          title: Text(vm.error!),
                          trailing: TextButton(
                              onPressed: vm.retry, child: Text(S.t('retry', lang))),
                        ),
                      ),
                    if (vm.micError)
                      Padding(
                          padding: const EdgeInsets.all(8), child: Text(S.t('mic_error', lang))),
                  ]),
                ),
              ),
              if (vm.callState == CallState.connected)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    _CallButton(
                      icon: vm.listening ? Icons.stop : Icons.mic,
                      label: S.t('talk', lang),
                      active: vm.listening,
                      onTap: vm.sending ? null : vm.toggleMic,
                    ),
                    _CallButton(
                      icon: Icons.keyboard,
                      label: S.t('keyboard', lang),
                      onTap: () => _typeSheet(vm, lang),
                    ),
                    _CallButton(
                      icon: Icons.subtitles_outlined,
                      label: S.t('transcript', lang),
                      onTap: () => _transcriptSheet(vm, lang),
                    ),
                    _CallButton(
                      icon: Icons.hearing,
                      label: S.t('hands_free', lang),
                      active: vm.autoListen,
                      onTap: vm.toggleAutoListen,
                    ),
                  ]),
                ),
              const SizedBox(height: 16),
              if (!ended)
                Column(children: [
                  Material(
                    color: Colors.red,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => _hangUp(vm, lang),
                      child: const Padding(
                        padding: EdgeInsets.all(20),
                        child: Icon(Icons.call_end, color: Colors.white, size: 32),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(S.t('hang_up', lang), style: tt.bodySmall),
                ]),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;
  const _CallButton({required this.icon, required this.label, this.active = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Material(
        color: active ? cs.primary : cs.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Icon(icon, color: active ? cs.onPrimary : cs.onSurface),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
