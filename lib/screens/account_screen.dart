import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../validation.dart';
import '../widgets/common.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false, _show = false;
  String? _emailError, _passwordError, _serverError, _loading;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(String which, Future<String?> Function() action) async {
    setState(() {
      _loading = which;
      _serverError = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() {
      _loading = null;
      _serverError = error;
      if (error == null) _password.clear();
    });
  }

  void _submit() {
    if (_loading != null) return;
    setState(() {
      _emailError = validateEmail(_email.text);
      _passwordError = _password.text.length < 6
          ? 'Use at least 6 characters.'
          : null;
      _serverError = null;
    });
    if (_emailError != null || _passwordError != null) return;
    _run(
      'email',
      () => appState.signIn(
        _email.text.trim(),
        _password.text,
        register: _register,
      ),
    );
  }

  List<Widget> _form() => [
    Text(
      _register ? 'Create account' : 'Welcome back',
      style: context.tt.headlineSmall,
    ),
    const SizedBox(height: 4),
    Text(
      'Sign in to save your quiz history.',
      style: context.tt.bodyLarge?.copyWith(color: context.cs.onSurfaceVariant),
    ),
    const SizedBox(height: 18),
    TextField(
      controller: _email,
      enabled: _loading == null,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      autofillHints: const [AutofillHints.email],
      onChanged: (_) {
        if (_emailError != null) setState(() => _emailError = null);
      },
      decoration: InputDecoration(
        labelText: 'Email',
        prefixIcon: const Icon(Icons.mail_outline),
        errorText: _emailError,
      ),
    ),
    const SizedBox(height: 14),
    TextField(
      controller: _password,
      enabled: _loading == null,
      obscureText: !_show,
      autofillHints: [
        _register ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onSubmitted: (_) => _submit(),
      onChanged: (_) {
        if (_passwordError != null) setState(() => _passwordError = null);
      },
      decoration: InputDecoration(
        labelText: 'Password',
        prefixIcon: const Icon(Icons.lock_outline),
        errorText: _passwordError,
        suffixIcon: IconButton(
          tooltip: _show ? 'Hide password' : 'Show password',
          onPressed: () => setState(() => _show = !_show),
          icon: Icon(
            _show ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
        ),
      ),
    ),
    if (_serverError != null) ...[
      const SizedBox(height: 14),
      InfoBanner(
        authMessages[_serverError]!,
        kind: BannerKind.error,
        icon: _serverError == 'network' ? Icons.wifi_off : Icons.error_outline,
      ),
    ],
    const SizedBox(height: 16),
    BigButton(
      label: _register ? 'Create account' : 'Sign in',
      loading: _loading == 'email',
      onPressed: _submit,
    ),
    TextButton(
      onPressed: () => setState(() {
        _register = !_register;
        _emailError = _passwordError = _serverError = null;
      }),
      child: Text(
        _register ? 'I already have an account' : 'New here? Create an account',
      ),
    ),
    Row(
      children: [
        const Expanded(child: Divider()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: context.tt.bodyMedium),
        ),
        const Expanded(child: Divider()),
      ],
    ),
    const SizedBox(height: 12),
    BigButton(
      label: 'Continue as guest',
      icon: Icons.person_outline,
      secondary: true,
      loading: _loading == 'guest',
      onPressed: () {
        if (_loading == null) _run('guest', appState.signInAsGuest);
      },
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account')),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: appState,
        builder: (context, _) {
          if (!appState.firebaseReady) {
            return const Page720(
              children: [
                AppCard(
                  child: EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Firebase is not set up yet',
                    message:
                        'Sign in needs a Firebase project. You can still create and download quizzes without an account.',
                  ),
                ),
              ],
            );
          }
          final user = appState.user;
          if (user == null) return Page720(children: _form());
          final guest = user.isAnonymous;
          return Page720(
            children: [
              const SizedBox(height: 16),
              Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: context.cs.primaryContainer,
                  foregroundColor: context.cs.onPrimaryContainer,
                  child: guest || (user.email ?? '').isEmpty
                      ? const Icon(Icons.person_outline, size: 34)
                      : Text(
                          user.email![0].toUpperCase(),
                          style: context.tt.headlineSmall,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                guest ? 'Guest account' : (user.email ?? ''),
                style: context.tt.titleMedium,
                textAlign: TextAlign.center,
              ),
              Text(
                guest
                    ? "Your quizzes are saved to this device's guest account."
                    : 'Your quizzes are saved to your account.',
                textAlign: TextAlign.center,
                style: context.tt.bodyLarge?.copyWith(
                  color: context.cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.history),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        plural(appState.history.length, 'saved quiz'),
                        style: context.tt.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              BigButton(
                label: 'Sign out',
                icon: Icons.logout,
                secondary: true,
                onPressed: appState.signOut,
              ),
            ],
          );
        },
      ),
    ),
  );
}
