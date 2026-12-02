import '../../../core/config/api_paths.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'user.dart';

class AuthRepository {
  AuthRepository(this._api);

  final ApiClient _api;

  /// `POST /api/v1/login` — respons disahkan (200):
  /// `{"data": {...user}, "token": "...", "token_type": "Bearer"}`.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final json = await _api.postJson(
      ApiPaths.login,
      auth: false,
      body: {'email': email, 'password': password},
    );
    final result = _parseAuthResult(json);
    if (result.token == null) {
      throw const ServerException(null, AppStrings.errorUnexpectedResponse);
    }
    return result;
  }

  /// `POST /api/v1/register`.
  ///
  /// Respons kejayaan BELUM disahkan (ujian akan mencipta akaun sebenar).
  /// Diandaikan sama seperti login; jika tiada `token`, [AuthResult.token]
  /// ialah null dan pengguna diminta log masuk.
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _api.postJson(
      ApiPaths.register,
      auth: false,
      body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    return _parseAuthResult(json);
  }

  /// `GET /api/v1/me` dengan Bearer token — disahkan: `{"data": {...user}}`.
  Future<User> me() async {
    final json = await _api.getJson(ApiPaths.me);
    final data = json['data'];
    if (data is! Map<String, dynamic>) {
      throw const ServerException(200, AppStrings.errorUnexpectedResponse);
    }
    try {
      return User.fromJson(data);
    } on FormatException {
      throw const ServerException(200, AppStrings.errorUnexpectedResponse);
    }
  }

  /// `POST /api/v1/logout` — disahkan: 204 tanpa kandungan.
  /// 401 di sini tidak dianggap "sesi tamat" kerana pengguna memang keluar.
  Future<void> logout() =>
      _api.postNoContent(ApiPaths.logout, notifyUnauthorized: false);

  static AuthResult _parseAuthResult(Map<String, dynamic> json) {
    final token = json['token'];
    final data = json['data'];
    User? user;
    if (data is Map<String, dynamic>) {
      try {
        user = User.fromJson(data);
      } on FormatException {
        user = null;
      }
    }
    return AuthResult(
      user: user,
      token: token is String && token.isNotEmpty ? token : null,
    );
  }
}
