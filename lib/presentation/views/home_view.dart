import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/strings.dart';
import '../../domain/curriculum.dart';
import '../../domain/memory_models.dart';
import '../../domain/memory_usecase.dart';
import '../../domain/models.dart';
import '../viewmodels/app_viewmodel.dart';
import '../widgets/speak_widgets.dart';
import '../widgets/tutor_avatar.dart';
import 'chat_view.dart';
import 'lesson_view.dart';
import 'settings_view.dart';
import 'test_view.dart';
import 'vocab_view.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});
  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late Cefr selected = context.read<AppViewModel>().unlocked;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    final lang = app.lang;
    final topics = Curriculum.of(selected);
    final unlocked = app.isLevelUnlocked(selected);
    final done = app.doneIn(selected);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('app', lang)),
        actions: [
          const SpeedMenuButton(),
          TextButton(
            onPressed: app.toggleLang,
            child: Text(lang == 'es' ? 'ES | en' : 'es | EN',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          IconButton(
            tooltip: S.t('theme', lang),
            icon: Icon(app.isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: app.toggleTheme,
          ),
          IconButton(
            tooltip: S.t('settings', lang),
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const SettingsView())),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!app.hasKey)
            MaterialBanner(
              content: Text(S.t('no_key', lang)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (_) => const SettingsView())),
                  child: Text(S.t('settings', lang)),
                )
              ],
            ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final l in Cefr.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: app.isLevelUnlocked(l) ? null : const Icon(Icons.lock, size: 16),
                      label: Text(l.label),
                      selected: selected == l,
                      onSelected: (_) => setState(() => selected = l),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${S.t('progress', lang)} ${selected.label}: $done/${topics.length}'),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: topics.isEmpty ? 0 : done / topics.length),
                if (!unlocked)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(S.t('locked', lang), style: TextStyle(color: cs.error)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final t in topics)
                  Card(
                    child: ListTile(
                      enabled: unlocked,
                      leading: Icon(
                        app.completed.contains(t.id)
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: app.completed.contains(t.id) ? Colors.green : null,
                      ),
                      title: Text(t.title(lang)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.style_outlined),
                            tooltip: S.t('vocab', lang),
                            onPressed: unlocked
                                ? () => Navigator.push(context,
                                    MaterialPageRoute(builder: (_) => VocabView(topic: t)))
                                : null,
                          ),
                          IconButton(
                            icon: const Icon(Icons.call),
                            tooltip: S.t('practice_chat', lang),
                            onPressed: unlocked ? () => pickTutorAndChat(context, t) : null,
                          ),
                        ],
                      ),
                      onTap: unlocked
                          ? () => Navigator.push(context,
                              MaterialPageRoute(builder: (_) => LessonView(topic: t)))
                          : null,
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.quiz),
        label: Text('${S.t('level_test', lang)} ${selected.label}'),
        onPressed: () {
          if (!unlocked || !app.levelComplete(selected)) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(S.t('test_locked', lang))));
            return;
          }
          Navigator.push(context, MaterialPageRoute(builder: (_) => TestView(level: selected)));
        },
      ),
    );
  }
}

/// Hoja inferior para elegir personaje y abrir la conversación.
Future<void> pickTutorAndChat(BuildContext context, Topic topic) {
  final lang = context.read<AppViewModel>().lang;
  final memUc = context.read<MemoryUseCase>();
  final tutors = Curriculum.tutorsFor(topic.level);
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(S.t('choose_tutor', lang), style: Theme.of(sheetCtx).textTheme.titleMedium),
          ),
          for (final tutor in tutors)
            ListTile(
              leading: TutorAvatar(tutor: tutor, size: 48),
              title: Text(tutor.name),
              isThreeLine: true,
              subtitle: FutureBuilder<TutorMemory>(
                future: memUc.load(tutor.id),
                builder: (_, snap) {
                  final m = snap.data;
                  final base = tutor.role(lang);
                  if (m == null || m.isEmpty) return Text(base);
                  final es = lang == 'es';
                  return Text('$base\n${es ? 'Llamadas' : 'Calls'}: ${m.calls}'
                      ' · ${es ? 'Nivel de conversación' : 'Conversation level'}: ${m.stage}/10');
                },
              ),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ChatView(tutor: tutor, topic: topic)));
              },
            ),
        ],
      ),
    ),
  );
}
