import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storan token akses.
abstract interface class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// Token disimpan dalam Keychain (iOS) / Keystore (Android) melalui
/// flutter_secure_storage, dengan salinan dalam memori untuk setiap
/// permintaan API.
class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _key = 'auth_token';

  final FlutterSecureStorage _storage;
  String? _cached;
  bool _loaded = false;

  @override
  Future<String?> read() async {
    if (_loaded) return _cached;
    try {
      _cached = await _storage.read(key: _key);
    } on PlatformException {
      // Kunci tidak dapat dinyahsulit (cth. selepas pemulihan backup):
      // buang dan anggap tiada sesi.
      await _safeDelete();
      _cached = null;
    }
    _loaded = true;
    return _cached;
  }

  @override
  Future<void> write(String token) async {
    await _storage.write(key: _key, value: token);
    _cached = token;
    _loaded = true;
  }

  @override
  Future<void> delete() async {
    _cached = null;
    _loaded = true;
    await _safeDelete();
  }

  Future<void> _safeDelete() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      // Abaikan: tiada apa yang boleh dibuat lagi.
    }
  }
}
