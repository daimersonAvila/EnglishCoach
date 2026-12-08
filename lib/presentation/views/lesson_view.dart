import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/models.dart';
import '../../domain/usecases.dart';
import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/speak_widgets.dart';
import '../widgets/word_text.dart';
import 'home_view.dart';

class LessonView extends StatelessWidget {
  final Topic topic;
  const LessonView({super.key, required this.topic});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => LessonViewModel(c.read<UseCases>().lesson, c.read<AppViewModel>(), topic)..load(),
      child: _LessonBody(topic: topic),
    );
  }
}

class _LessonBody extends StatelessWidget {
  final Topic topic;
  const _LessonBody({required this.topic});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LessonViewModel>();
    final lang = context.watch<AppViewModel>().lang;

    Widget body;
    if (vm.loading) {
      body = LoadingView(S.t('loading_lesson', lang));
    } else if (vm.error != null) {
      body = ErrorView(message: vm.error!, retryLabel: S.t('retry', lang), onRetry: () => vm.load());
    } else {
      switch (vm.stage) {
        case LessonStage.read:
          body = _readStage(context, vm, lang);
        case LessonStage.vocab:
          body = _vocabStage(context, vm, lang);
        case LessonStage.practice:
          body = _practiceStage(context, vm, lang);
        case LessonStage.done:
          body = _doneStage(context, vm, lang);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(topic.title(lang), overflow: TextOverflow.ellipsis),
        actions: const [SpeedMenuButton()],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _readStage(BuildContext context, LessonViewModel vm, String lang) {
    final l = vm.lesson!;
    final tt = Theme.of(context).textTheme;
    final es = lang == 'es';
    final explanation = es ? l.explanationEs : l.explanationEn;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(S.t('step_read', lang), style: tt.titleLarge),
        const SizedBox(height: 4),
        Text(S.t('tap_word_hint', lang), style: tt.bodySmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: WordText(l.inputText, style: tt.bodyLarge)),
              SpeakButton(text: l.inputText),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(S.t('step_rule', lang), style: tt.titleLarge)),
          SpeakButton(text: explanation, locale: es ? 'es-ES' : 'en-US'),
        ]),
        const SizedBox(height: 8),
        Text(explanation, style: tt.bodyLarge),
        const SizedBox(height: 16),
        Text(S.t('examples', lang), style: tt.titleMedium),
        for (final e in l.examples)
          ListTile(
            dense: true,
            leading: const Icon(Icons.chevron_right),
            title: WordText(e),
            trailing: SpeakButton(text: e),
          ),
        const SizedBox(height: 12),
        FilledButton(onPressed: vm.nextStage, child: Text(S.t('next', lang))),
      ],
    );
  }

  Widget _vocabStage(BuildContext context, LessonViewModel vm, String lang) {
    final tt = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(S.t('step_vocab', lang), style: tt.titleLarge),
        const SizedBox(height: 8),
        for (final v in vm.lesson!.vocab)
          Card(
            child: ListTile(
              title: Text('${v.word}  —  ${v.meaning}'),
              subtitle: WordText(v.example),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                SpeakButton(text: v.word),
                SpeakButton(text: v.example, icon: Icons.record_voice_over, size: 20),
              ]),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(onPressed: vm.nextStage, child: Text(S.t('next', lang))),
      ],
    );
  }

  Widget _practiceStage(BuildContext context, LessonViewModel vm, String lang) {
    final tt = Theme.of(context).textTheme;
    final total = vm.lesson!.exercises.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('${S.t('step_practice', lang)}  (${vm.qIndex + 1}/$total)', style: tt.titleLarge),
        const SizedBox(height: 12),
        QuestionView(
          question: vm.question,
          selected: vm.selected,
          revealed: vm.revealed,
          onSelect: vm.select,
        ),
        if (vm.revealed) ...[
          const SizedBox(height: 8),
          Text(
            vm.selected == vm.question.answer ? S.t('correct', lang) : S.t('wrong', lang),
            style: tt.titleMedium?.copyWith(
                color: vm.selected == vm.question.answer ? Colors.green : Colors.red),
          ),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(vm.question.explanation)),
            SpeakButton(text: vm.question.explanation, locale: 'es-ES'),
          ]),
        ],
        const SizedBox(height: 16),
        vm.revealed
            ? FilledButton(
                onPressed: vm.nextQuestion,
                child: Text(vm.qIndex + 1 < total ? S.t('next', lang) : S.t('finish', lang)))
            : FilledButton(
                onPressed: vm.selected == null ? null : vm.check, child: Text(S.t('check', lang))),
      ],
    );
  }

  Widget _doneStage(BuildContext context, LessonViewModel vm, String lang) {
    final pct = (vm.score * 100).round();
    final ok = vm.score >= 0.6;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ok ? Icons.emoji_events : Icons.refresh,
                size: 64, color: ok ? Colors.amber : null),
            const SizedBox(height: 12),
            Text('${S.t('score', lang)}: $pct%', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(ok ? S.t('lesson_done', lang) : S.t('lesson_retry', lang), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            if (ok)
              FilledButton.icon(
                icon: const Icon(Icons.call),
                label: Text(S.t('practice_chat', lang)),
                onPressed: () => pickTutorAndChat(context, topic),
              )
            else
              FilledButton(onPressed: vm.restartPractice, child: Text(S.t('retry', lang))),
            const SizedBox(height: 8),
            TextButton(onPressed: () => Navigator.pop(context), child: Text(S.t('back', lang))),
          ],
        ),
      ),
    );
  }
}
