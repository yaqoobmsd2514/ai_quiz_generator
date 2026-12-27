import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'create_screen.dart';
import 'history_screen.dart';
import 'preview_screen.dart';

void _push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: appState,
    builder: (context, _) {
      final user = appState.user;
      final history = appState.history;
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: const Row(
            children: [
              AppLogo(size: 34),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'AI Quiz Generator',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'History',
              onPressed: () => _push(context, const HistoryScreen()),
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: 'Account',
              onPressed: () => _push(context, const AccountScreen()),
              icon: user == null
                  ? const Icon(Icons.person_outline)
                  : CircleAvatar(
                      radius: 15,
                      backgroundColor: context.cs.primaryContainer,
                      foregroundColor: context.cs.onPrimaryContainer,
                      child: user.isAnonymous || (user.email ?? '').isEmpty
                          ? const Icon(Icons.person_outline, size: 18)
                          : Text(
                              user.email![0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Page720(
            children: [
              const _Hero(),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent quizzes',
                      style: context.tt.titleMedium,
                    ),
                  ),
                  if (history.isNotEmpty)
                    TextButton(
                      onPressed: () => _push(context, const HistoryScreen()),
                      child: const Text('View all'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (history.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: Icons.description_outlined,
                    title: 'No quizzes yet',
                    message:
                        'Upload a document and your first quiz will appear here.',
                  ),
                )
              else
                QuizList(
                  rows: [
                    for (final q in history.take(5))
                      QuizRow(
                        quiz: q,
                        onOpen: () => _push(
                          context,
                          PreviewScreen(quiz: q, fromHistory: true),
                        ),
                      ),
                  ],
                ),
              if (history.isNotEmpty && user == null) ...[
                const SizedBox(height: 12),
                Text(
                  'Sign in (account icon) to keep your quizzes saved across sessions.',
                  style: context.tt.bodyMedium?.copyWith(
                    color: context.cs.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [context.qc.heroStart, context.qc.heroEnd],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI Quiz Generator',
                    style: context.tt.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Create quizzes from your study materials',
                    style: context.tt.bodyLarge?.copyWith(
                      color: Colors.white.withValues(alpha: .9),
                    ),
                  ),
                ],
              ),
            ),
            const ExcludeSemantics(
              child: Icon(
                Icons.fact_check_outlined,
                size: 72,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF3730A3),
          ),
          onPressed: () => _push(context, const CreateScreen()),
          icon: const Icon(Icons.add),
          label: const Text('Create Quiz'),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 16,
              color: Colors.white,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Questions come only from your document',
                style: context.tt.bodyMedium?.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
