import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/models.dart';
import '../../domain/usecases.dart';
import '../viewmodels/app_viewmodel.dart';
import '../viewmodels/test_viewmodel.dart';
import '../widgets/common.dart';
import '../widgets/speak_widgets.dart';

class TestView extends StatelessWidget {
  final Cefr level;
  const TestView({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (c) => TestViewModel(c.read<UseCases>().test, c.read<AppViewModel>(), level)..load(),
      child: _TestBody(level: level),
    );
  }
}

class _TestBody extends StatelessWidget {
  final Cefr level;
  const _TestBody({required this.level});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TestViewModel>();
    final app = context.watch<AppViewModel>();
    final lang = app.lang;
    final tt = Theme.of(context).textTheme;

    Widget body;
    if (vm.loading) {
      body = LoadingView(S.t('generating_test', lang));
    } else if (vm.error != null) {
      body = ErrorView(message: vm.error!, retryLabel: S.t('retry', lang), onRetry: vm.load);
    } else if (vm.finished) {
      final pct = (vm.score * 100).round();
      final isLast = level.next == null;
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(vm.passed ? Icons.emoji_events : Icons.menu_book,
                size: 72, color: vm.passed ? Colors.amber : null),
            const SizedBox(height: 12),
            Text('${S.t('score', lang)}: $pct%', style: tt.headlineMedium),
            const SizedBox(height: 8),
            Text(
              vm.passed ? S.t(isLast ? 'passed_last' : 'passed', lang) : S.t('failed', lang),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (!vm.passed) FilledButton(onPressed: vm.load, child: Text(S.t('retry', lang))),
            TextButton(onPressed: () => Navigator.pop(context), child: Text(S.t('back', lang))),
          ]),
        ),
      );
    } else {
      final last = vm.index + 1 == vm.questions.length;
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('${S.t('question', lang)} ${vm.index + 1}/${vm.questions.length}', style: tt.titleLarge),
          const SizedBox(height: 4),
          LinearProgressIndicator(value: (vm.index + 1) / vm.questions.length),
          const SizedBox(height: 16),
          QuestionView(
            question: vm.question,
            selected: vm.selected,
            revealed: false,
            onSelect: vm.select,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: vm.selected == null ? null : vm.next,
            child: Text(last ? S.t('finish', lang) : S.t('next', lang)),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${S.t('test_title', lang)} ${level.label}'),
        actions: const [SpeedMenuButton()],
      ),
      body: SafeArea(child: body),
    );
  }
}
