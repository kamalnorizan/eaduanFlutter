import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'core/constants/app_strings.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/session_controller.dart';
import 'features/complaints/data/complaints_repository.dart';
import 'features/complaints/new_complaint/photo_picker.dart';

class EaduanApp extends StatefulWidget {
  const EaduanApp({
    super.key,
    required this.session,
    required this.complaints,
    this.photoPicker,
  });

  final SessionController session;
  final ComplaintsRepository complaints;

  /// Lalai: [DevicePhotoPicker] (image_picker).
  final PhotoPicker? photoPicker;

  @override
  State<EaduanApp> createState() => _EaduanAppState();
}

class _EaduanAppState extends State<EaduanApp> {
  late final PhotoPicker _photoPicker =
      widget.photoPicker ?? DevicePhotoPicker();

  @override
  Widget build(BuildContext context) {
    return AppScope(
      session: widget.session,
      complaints: widget.complaints,
      photoPicker: _photoPicker,
      child: MaterialApp(
        title: AppStrings.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        home: const AuthGate(),
        routes: AppRoutes.routes,
      ),
    );
  }
}
