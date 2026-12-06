import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/usecases.dart';
import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../widgets/tutor_avatar.dart';

class ChatView extends StatelessWidget {
  final Tutor tutor;
  final Topic topic;
  const ChatView({super.key, required this.tutor, required this.topic});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => ChatViewModel(c.read<UseCases>().chat, c.read<SpeechPort>(),
          c.read<AppViewModel>(), tutor, topic)
        ..start(),
      child: _ChatBody(tutor: tutor, topic: topic),
    );
  }
}

class _ChatBody extends StatefulWidget {
  final Tutor tutor;
  final Topic topic;
  const _ChatBody({required this.tutor, required this.topic});
  @override
  State<_ChatBody> createState() => _ChatBodyState();
}

class _ChatBodyState extends State<_ChatBody> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 120,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChatViewModel>();
    final lang = context.watch<AppViewModel>().lang;
    final cs = Theme.of(context).colorScheme;
    _toEnd();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.tutor.name),
        actions: [
          IconButton(
            tooltip: S.t('end_chat', lang),
            icon: const Icon(Icons.assignment_turned_in_outlined),
            onPressed: vm.messages.length < 2 ? null : () => _summary(vm, lang),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(children: [
                TutorAvatar(tutor: widget.tutor, mood: vm.mood, size: 110),
                const SizedBox(height: 4),
                Text('${widget.tutor.role(lang)}  ·  ${widget.topic.title(lang)}',
                    style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
              ]),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.all(12),
                children: [
                  for (final m in vm.messages) _bubble(context, m, vm, lang, cs),
                  if (vm.sending)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                              width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))),
                    ),
                  if (vm.error != null)
                    Card(
                      color: cs.errorContainer,
                      child: ListTile(
                        title: Text(vm.error!),
                        trailing: TextButton(
                          onPressed: vm.retry,
                          child: Text(S.t('retry', lang)),
                        ),
                      ),
                    ),
                  if (vm.micError)
                    Padding(
                        padding: const EdgeInsets.all(8), child: Text(S.t('mic_error', lang))),
                ],
              ),
            ),
            if (vm.listening)
              Container(
                width: double.infinity,
                color: cs.primaryContainer,
                padding: const EdgeInsets.all(10),
                child: Text(vm.draft.isEmpty ? S.t('listening', lang) : vm.draft),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(children: [
                IconButton.filledTonal(
                  icon: Icon(vm.listening ? Icons.stop : Icons.mic),
                  onPressed: vm.sending ? null : vm.toggleMic,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: S.t('type_msg', lang),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    onSubmitted: (t) {
                      vm.send(t);
                      _ctrl.clear();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.send),
                  onPressed: vm.sending
                      ? null
                      : () {
                          vm.send(_ctrl.text);
                          _ctrl.clear();
                        },
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage m, ChatViewModel vm, String lang, ColorScheme cs) {
    final mine = m.fromUser;
    return Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(12),
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
          decoration: BoxDecoration(
            color: mine ? cs.primary : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(m.text, style: TextStyle(color: mine ? cs.onPrimary : cs.onSurface)),
            ),
            if (!mine)
              InkWell(
                onTap: () => vm.replay(m.text),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(Icons.volume_up, size: 18, color: cs.onSurfaceVariant),
                ),
              ),
          ]),
        ),
        if (m.correction != null)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.all(10),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('${S.t('correction', lang)}: ${m.correction}',
                style: TextStyle(color: cs.onTertiaryContainer, fontSize: 13)),
          ),
      ],
    );
  }
}
