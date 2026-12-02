import 'package:flutter/foundation.dart';

import '../../core/network/api_exception.dart';
import '../../core/storage/token_storage.dart';
import 'data/auth_repository.dart';
import 'data/user.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

/// Keadaan sesi pengguna. Sesi dianggap sah hanya selepas
/// `GET /api/v1/me` berjaya dengan Bearer token.
class SessionController extends ChangeNotifier {
  SessionController({required this._repository, required this._storage});

  final AuthRepository _repository;
  final TokenStorage _storage;

  SessionStatus _status = SessionStatus.unknown;
  SessionStatus get status => _status;

  User? _user;
  User? get user => _user;

  /// Ralat semasa memulihkan sesi (cth. tiada rangkaian).
  ApiException? _restoreError;
  ApiException? get restoreError => _restoreError;

  bool _sessionExpired = false;

  /// Pulangkan `true` sekali sahaja selepas sesi tamat (401).
  bool takeSessionExpired() {
    final expired = _sessionExpired;
    _sessionExpired = false;
    return expired;
  }

  /// Dipanggil semasa aplikasi dibuka: semak token tersimpan dengan `/me`.
  Future<void> restore() async {
    _restoreError = null;
    if (_status != SessionStatus.unknown) {
      _status = SessionStatus.unknown;
    }
    notifyListeners();

    final token = await _storage.read();
    if (token == null) {
      _setUnauthenticated();
      return;
    }
    try {
      _user = await _repository.me();
      _status = SessionStatus.authenticated;
      notifyListeners();
    } on UnauthorizedException {
      // [expire] sudah dipanggil oleh ApiClient.onUnauthorized.
      if (_status == SessionStatus.unknown) await _clearAndSignOut();
    } on ApiException catch (e) {
      // Kekal pada skrin permulaan dengan pilihan "Cuba lagi".
      _restoreError = e;
      notifyListeners();
    }
  }

  /// Muat semula profil daripada `GET /api/v1/me` (cth. tarik untuk muat
  /// semula di Papan Pemuka). 401 dikendalikan oleh [expire].
  Future<void> refreshUser() async {
    if (_status != SessionStatus.authenticated) return;
    final user = await _repository.me();
    if (_status != SessionStatus.authenticated) return;
    _user = user;
    notifyListeners();
  }

  /// Log masuk, simpan token, kemudian sahkan sesi dengan `/me`.
  Future<void> login({required String email, required String password}) async {
    final result = await _repository.login(email: email, password: password);
    await _verifyAndStart(result.token!);
  }

  /// Daftar akaun. Pulangkan `true` jika sesi terus dimulakan; `false` jika
  /// respons tiada token dan pengguna perlu log masuk sendiri.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final result = await _repository.register(
      name: name,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
    final token = result.token;
    if (token == null) return false;
    await _verifyAndStart(token);
    return true;
  }

  /// Batalkan token di pelayan (204), kemudian buang token tempatan.
  /// Token tempatan sentiasa dibuang walaupun permintaan gagal.
  Future<void> logout() async {
    try {
      await _repository.logout();
    } on ApiException {
      // Abaikan: pengguna tetap dikeluarkan dari peranti ini.
    } finally {
      await _clearAndSignOut();
    }
  }

  /// Dipanggil oleh ApiClient apabila permintaan bertoken menerima 401.
  void expire() {
    final hadSession =
        _status == SessionStatus.authenticated ||
        _status == SessionStatus.unknown;
    if (!hadSession) return;
    _sessionExpired = true;
    _clearAndSignOut();
  }

  Future<void> _verifyAndStart(String token) async {
    await _storage.write(token);
    try {
      _user = await _repository.me();
    } catch (_) {
      await _storage.delete();
      rethrow;
    }
    _restoreError = null;
    _status = SessionStatus.authenticated;
    notifyListeners();
  }

  Future<void> _clearAndSignOut() async {
    _setUnauthenticated();
    await _storage.delete();
  }

  void _setUnauthenticated() {
    _user = null;
    _restoreError = null;
    _status = SessionStatus.unauthenticated;
    notifyListeners();
  }
}
