import 'dart:async';

import 'package:flutter/material.dart';

import 'app.dart';
import 'core/network/api_client.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/session_controller.dart';
import 'features/complaints/data/complaints_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = SecureTokenStorage();
  final api = ApiClient(tokenProvider: storage.read);
  final session = SessionController(
    repository: AuthRepository(api),
    storage: storage,
  );
  // 401 pada mana-mana permintaan bertoken = sesi tamat.
  api.onUnauthorized = session.expire;

  runApp(EaduanApp(session: session, complaints: ComplaintsRepository(api)));
  unawaited(session.restore());
}
