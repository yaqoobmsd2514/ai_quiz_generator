import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuizApp());
}

class QuizApp extends StatefulWidget {
  const QuizApp({super.key});

  @override
  State<QuizApp> createState() => _QuizAppState();
}

class _QuizAppState extends State<QuizApp> {
  late final Future<void> _ready = appState.init();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'AI Quiz Generator',
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    home: FutureBuilder<void>(
      future: _ready,
      builder: (context, snapshot) =>
          snapshot.connectionState == ConnectionState.done
          ? const HomeScreen()
          : const _Splash(),
    ),
  );
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 104),
            const SizedBox(height: 18),
            Text('AI Quiz Generator', style: context.tt.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Create quizzes from your study materials',
              textAlign: TextAlign.center,
              style: context.tt.bodyLarge?.copyWith(
                color: context.cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 26),
            const CircularProgressIndicator(semanticsLabel: 'Loading'),
          ],
        ),
      ),
    ),
  );
}
