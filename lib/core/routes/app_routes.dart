import 'package:flutter/material.dart';

import '../../features/auth/register_screen.dart';

/// Laluan bernama. Skrin akar (Splash / Log Masuk / Papan Pemuka) dipilih
/// oleh AuthGate mengikut status sesi; skrin lain ditolak di atasnya.
abstract final class AppRoutes {
  static const String register = '/daftar';

  static final Map<String, WidgetBuilder> routes = {
    register: (_) => const RegisterScreen(),
  };
}
