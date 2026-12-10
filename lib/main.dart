import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'adapters/gemini_adapter.dart';
import 'adapters/speech_adapter.dart';
import 'adapters/storage_adapter.dart';
import 'core/app_theme.dart';
import 'domain/ports.dart';
import 'domain/mascot_usecase.dart';
import 'domain/memory_usecase.dart';
import 'domain/screen_translate_usecase.dart';
import 'domain/translate_usecase.dart';
import 'domain/usecases.dart';
import 'domain/vocab_usecase.dart';
import 'presentation/viewmodels/app_viewmodel.dart';
import 'presentation/viewmodels/mascot_viewmodel.dart';
import 'presentation/widgets/mascot_overlay.dart';
import 'presentation/views/home_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Adaptadores (infraestructura)
  final storage = StorageAdapter();
  final speech = SpeechAdapter();
  final app = AppViewModel(storage);
  await app.load();
  final ai = GeminiAdapter(keyProvider: () => app.apiKey, modelProvider: () => app.model);

  // Casos de uso (dominio) conectados a los puertos
  final useCases = UseCases(GetLessonUseCase(ai, storage), ChatUseCase(ai), LevelTestUseCase(ai));

  final mascot = MascotViewModel(MascotUseCase(ai), ScreenTranslateUseCase(ai), speech, app);

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider<AppViewModel>.value(value: app),
      Provider<SpeechPort>.value(value: speech),
      Provider<UseCases>.value(value: useCases),
      Provider<VocabUseCase>.value(value: VocabUseCase(ai, storage)),
      Provider<TranslateUseCase>.value(value: TranslateUseCase(ai, storage)),
      Provider<MemoryUseCase>.value(value: MemoryUseCase(ai, storage)),
      ChangeNotifierProvider<MascotViewModel>.value(value: mascot),
    ],
    child: const EnglishCoachApp(),
  ));
}

class EnglishCoachApp extends StatelessWidget {
  const EnglishCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    return MaterialApp(
      title: 'English Coach',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: app.themeMode,
      builder: (context, child) => MascotHost(child: child ?? const SizedBox.shrink()),
      home: const HomeView(),
    );
  }
}
