import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'account_screen.dart';
import 'preview_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quiz history')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          final signedIn = appState.user != null;
          if (appState.history.isEmpty) {
            return Page720(
              children: [
                AppCard(
                  child: EmptyState(
                    icon: Icons.description_outlined,
                    title: 'No saved quizzes',
                    message: signedIn
                        ? 'Quizzes you generate will be saved here.'
                        : 'Quizzes are kept only for this session. Sign in to save them permanently.',
                    action: signedIn
                        ? null
                        : BigButton(
                            label: 'Sign in',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const AccountScreen(),
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            );
          }
          return Page720(
            children: [
              if (!signedIn) ...[
                const InfoBanner(
                  'Quizzes are kept only for this session. Sign in to save them permanently.',
                ),
                const SizedBox(height: 14),
              ],
              QuizList(
                rows: [
                  for (final q in appState.history)
                    QuizRow(
                      quiz: q,
                      onOpen: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              PreviewScreen(quiz: q, fromHistory: true),
                        ),
                      ),
                      onDelete: () async {
                        final ok = await confirmDialog(
                          context,
                          title: 'Delete quiz?',
                          body:
                              '"${q.title}" will be removed from your history.',
                          action: 'Delete',
                          destructive: true,
                        );
                        if (ok) appState.delete(q);
                      },
                    ),
                ],
              ),
            ],
          );
        },
      ),
    ),
  );
}
