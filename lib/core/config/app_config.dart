/// Konfigurasi aplikasi.
///
/// Base URL boleh ditukar semasa build/run tanpa mengubah kod:
///
/// ```sh
/// flutter run --dart-define=BASE_URL=http://myapi.test
/// ```
///
/// Base URL ialah hos sahaja (tanpa `/api/v1`) kerana setiap laluan dalam
/// [ApiPaths] sudah bermula dengan `/api/v1`.
abstract final class AppConfig {
  static const String appName = 'e-Aduan';

  static const String defaultBaseUrl = 'https://aduan.akaun2u.my';

  static const String _rawBaseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: defaultBaseUrl,
  );

  /// Base URL tanpa garis miring di hujung.
  static final String baseUrl = _rawBaseUrl.trim().replaceAll(
    RegExp(r'/+$'),
    '',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  /// Bina [Uri] penuh daripada laluan API, cth. `apiUri(ApiPaths.login)`.
  static Uri apiUri(String path, {Map<String, String>? query}) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$normalizedPath');
    return (query == null || query.isEmpty)
        ? uri
        : uri.replace(queryParameters: query);
  }
}
