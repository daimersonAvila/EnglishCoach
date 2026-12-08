import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/models.dart';
import '../../domain/ports.dart';
import '../../domain/vocab_usecase.dart';
import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/vocab_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/speak_widgets.dart';
import '../widgets/word_text.dart';

class VocabView extends StatelessWidget {
  final Topic topic;
  const VocabView({super.key, required this.topic});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => VocabViewModel(c.read<VocabUseCase>(), c.read<SpeechPort>(),
          c.read<AppViewModel>(), topic)
        ..load(),
      child: _VocabBody(topic: topic),
    );
  }
}

class _VocabBody extends StatelessWidget {
  final Topic topic;
  const _VocabBody({required this.topic});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<VocabViewModel>();
    final lang = context.watch<AppViewModel>().lang;

    Widget body;
    if (vm.loading) {
      body = LoadingView(S.t('loading_vocab', lang));
    } else if (vm.error != null) {
      body = ErrorView(message: vm.error!, retryLabel: S.t('retry', lang), onRetry: vm.load);
    } else {
      body = Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: SegmentedButton<VocabMode>(
            segments: [
              ButtonSegment(
                  value: VocabMode.learn,
                  icon: const Icon(Icons.style),
                  label: Text(S.t('vocab_learn', lang))),
              ButtonSegment(
                  value: VocabMode.quiz,
                  icon: const Icon(Icons.quiz_outlined),
                  label: Text(S.t('vocab_quiz', lang))),
            ],
            selected: {vm.mode},
            onSelectionChanged: (s) => vm.setMode(s.first),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: LinearProgressIndicator(
              value: vm.finished ? 1 : (vm.index + 1) / vm.cards.length),
        ),
        Expanded(
          child: vm.finished
              ? _summary(context, vm, lang)
              : vm.mode == VocabMode.learn
                  ? _learn(context, vm, lang)
                  : _quiz(context, vm, lang),
        ),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${S.t('vocab', lang)} · ${topic.title(lang)}', overflow: TextOverflow.ellipsis),
        actions: const [SpeedMenuButton()],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _learn(BuildContext context, VocabViewModel vm, String lang) {
    final c = vm.card;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GestureDetector(
          onTap: vm.flip,
          child: Card(
            elevation: 3,
            child: SizedBox(
              height: 340,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: vm.flipped
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(c.emoji, style: const TextStyle(fontSize: 56)),
                          const SizedBox(height: 8),
                          Text(c.word, style: tt.titleLarge),
                          const SizedBox(height: 8),
                          Text(c.meaning,
                              style: tt.headlineSmall?.copyWith(color: cs.primary),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          WordText(c.example,
                              style: tt.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
                              textAlign: TextAlign.center),
                          IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () => vm.speak(c.example)),
                        ])
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(c.emoji, style: const TextStyle(fontSize: 110)),
                          const SizedBox(height: 8),
                          Text(c.word,
                              style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center),
                          IconButton(
                              icon: const Icon(Icons.volume_up),
                              onPressed: () => vm.speak(c.word)),
                          Text(S.t('tap_flip', lang), style: tt.bodySmall),
                        ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (vm.flipped)
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: () => vm.answerLearn(false), child: Text(S.t('again', lang)))),
            const SizedBox(width: 12),
            Expanded(
                child: FilledButton(
                    onPressed: () => vm.answerLearn(true), child: Text(S.t('know', lang)))),
          ]),
      ],
    );
  }

  Widget _quiz(BuildContext context, VocabViewModel vm, String lang) {
    final c = vm.card;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text(c.emoji, style: const TextStyle(fontSize: 80)),
              const SizedBox(height: 8),
              Text(c.meaning, style: tt.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(S.t('quiz_prompt', lang), style: tt.bodySmall),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        for (final w in vm.options)
          Builder(builder: (_) {
            Color? bg;
            Color? border;
            if (vm.revealed) {
              if (w == c.word) {
                bg = Colors.green.withOpacity(0.18);
                border = Colors.green;
              } else if (w == vm.selected) {
                bg = Colors.red.withOpacity(0.18);
                border = Colors.red;
              }
            }
            return Card(
              color: bg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: border ?? cs.outlineVariant),
              ),
              child: ListTile(
                title: Text(w, style: tt.titleMedium),
                onTap: vm.revealed ? null : () => vm.pick(w),
              ),
            );
          }),
        if (vm.revealed) ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: WordText(c.example, style: const TextStyle(fontStyle: FontStyle.italic))),
            IconButton(icon: const Icon(Icons.volume_up), onPressed: () => vm.speak(c.word)),
          ]),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: vm.next,
            child: Text(vm.index + 1 < vm.cards.length ? S.t('next', lang) : S.t('finish', lang)),
          ),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context, VocabViewModel vm, String lang) {
    final total = vm.cards.length;
    final isLearn = vm.mode == VocabMode.learn;
    final n = isLearn ? vm.known : vm.correct;
    final other = isLearn ? VocabMode.quiz : VocabMode.learn;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.emoji_events, size: 64, color: Colors.amber),
          const SizedBox(height: 12),
          Text('${S.t('knew_n', lang)}: $n/$total',
              style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: vm.restart, child: Text(S.t('restart', lang))),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => vm.setMode(other),
            child: Text(other == VocabMode.quiz ? S.t('vocab_quiz', lang) : S.t('vocab_learn', lang)),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(S.t('back', lang))),
        ]),
      ),
    );
  }
}
