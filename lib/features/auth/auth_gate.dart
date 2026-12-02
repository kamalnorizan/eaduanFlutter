import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_strings.dart';
import '../home/home_shell.dart';
import '../splash/splash_screen.dart';
import 'login_screen.dart';
import 'session_controller.dart';

/// Memilih skrin akar mengikut status sesi:
/// tidak diketahui -> Splash, sah -> HomeShell (Papan Pemuka), tiada -> Log Masuk.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  SessionController? _session;
  SessionStatus? _lastStatus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = AppScope.read(context);
    if (!identical(session, _session)) {
      _session?.removeListener(_onSessionChanged);
      _session = session..addListener(_onSessionChanged);
      _lastStatus = session.status;
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    final session = _session!;
    if (session.status != _lastStatus) {
      _lastStatus = session.status;
      // Tutup skrin yang ditolak di atas gate (cth. Daftar Akaun, dialog)
      // supaya skrin akar baharu kelihatan.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    if (session.takeSessionExpired()) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text(AppStrings.errorUnauthorized)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppScope.watch(context);
    return switch (session.status) {
      SessionStatus.unknown => SplashScreen(
        error: session.restoreError?.message,
        onRetry: session.restore,
      ),
      SessionStatus.authenticated => const HomeShell(),
      SessionStatus.unauthenticated => const LoginScreen(),
    };
  }
}
