import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/env.dart';
import 'data/hisaab_repository.dart';
import 'l10n/strings.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Lang.load();

  if (Env.isConfigured) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      anonKey: Env.supabaseAnonKey,
    );
  }

  runApp(const HisaabApp());
}

class HisaabApp extends StatelessWidget {
  const HisaabApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds the whole tree when the language flips, so RTL and the
    // Nastaliq font apply everywhere at once.
    return ValueListenableBuilder<bool>(
      valueListenable: Lang.isUrdu,
      builder: (context, urdu, _) {
        return MaterialApp(
          title: 'Hisaab',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),
          builder: (context, child) => Directionality(
            textDirection: Lang.direction,
            child: child ?? const SizedBox.shrink(),
          ),
          home: Env.isConfigured ? const AuthGate() : const _SetupNeeded(),
        );
      },
    );
  }
}

/// Sends you to the login screen or the app depending on the Supabase session.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final loggedIn = HisaabRepository.instance.isLoggedIn;
        return loggedIn ? const HomeShell() : const LoginScreen();
      },
    );
  }
}

/// Shown when the app was built without --dart-define-from-file=.env.
/// Better a clear instruction than a blank screen and a network error.
class _SetupNeeded extends StatelessWidget {
  const _SetupNeeded();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.settings_ethernet,
                  size: 56, color: AppColors.primary),
              const SizedBox(height: 18),
              Text('Supabase is not configured', style: AppText.h2()),
              const SizedBox(height: 10),
              Text(
                'Create a .env file next to pubspec.yaml containing:\n\n'
                'project_URL=https://xxxx.supabase.co\n'
                'anon_public=eyJhbGci...\n\n'
                'then run with --dart-define-from-file=.env',
                textAlign: TextAlign.center,
                style: AppText.body(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
