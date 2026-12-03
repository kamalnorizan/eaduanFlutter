import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../constants/app_strings.dart';
import 'api_exception.dart';

typedef TokenProvider = Future<String?> Function();

/// Satu fail untuk permintaan `multipart/form-data`.
class MultipartUpload {
  const MultipartUpload({
    required this.field,
    required this.bytes,
    required this.filename,
  });

  final String field;
  final List<int> bytes;
  final String filename;
}

/// Klien HTTP untuk e-Aduan API.
///
/// - Sentiasa menghantar `Accept: application/json` supaya Laravel
///   memulangkan ralat dalam bentuk JSON.
/// - Permintaan `auth: true` menghantar `Authorization: Bearer <token>`.
/// - 401 pada permintaan bertoken memanggil [onUnauthorized] (sesi tamat).
class ApiClient {
  ApiClient({
    required this.tokenProvider,
    http.Client? httpClient,
    this.timeout = AppConfig.receiveTimeout,
  }) : _http = httpClient ?? http.Client();

  final TokenProvider tokenProvider;
  final http.Client _http;
  final Duration timeout;

  /// Dipanggil apabila permintaan bertoken menerima 401.
  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    bool auth = true,
  }) async {
    final response = await _send('GET', path, query: query, auth: auth);
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool auth = true,
  }) async {
    final response = await _send('POST', path, body: body, auth: auth);
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
  }) async {
    final response = await _send('PATCH', path, body: body);
    return _decodeObject(response);
  }

  /// Untuk endpoint yang memulangkan 204 tanpa kandungan (cth. logout).
  /// Badan respons kejayaan tidak dibaca sebagai JSON.
  Future<void> postNoContent(
    String path, {
    bool auth = true,
    bool notifyUnauthorized = true,
  }) async {
    await _send(
      'POST',
      path,
      auth: auth,
      notifyUnauthorized: notifyUnauthorized,
    );
  }

  /// `multipart/form-data` (cth. muat naik gambar). [files] dihantar dengan
  /// nama medan masing-masing, cth. `images[]`.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required List<MultipartUpload> files,
    Duration? timeout,
  }) async {
    final response = await _send(
      'POST',
      path,
      files: files,
      timeoutOverride: timeout ?? uploadTimeout,
    );
    return _decodeObject(response);
  }

  /// Tamat masa untuk muat naik (lebih panjang daripada permintaan biasa).
  static const Duration uploadTimeout = Duration(seconds: 90);

  void close() => _http.close();

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    List<MultipartUpload>? files,
    bool auth = true,
    bool notifyUnauthorized = true,
    Duration? timeoutOverride,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (auth) {
      final token = await tokenProvider();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    final uri = AppConfig.apiUri(path, query: query);
    final http.BaseRequest request;
    if (files != null) {
      request = http.MultipartRequest(method, uri)
        ..headers.addAll(headers)
        ..files.addAll([
          for (final f in files)
            // Laravel menyemak jenis daripada kandungan fail (disahkan:
            // muat naik tanpa Content-Type berjaya), jadi tidak perlu.
            http.MultipartFile.fromBytes(
              f.field,
              f.bytes,
              filename: f.filename,
            ),
        ]);
    } else {
      final plain = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) plain.body = jsonEncode(body);
      request = plain;
    }

    final limit = timeoutOverride ?? timeout;
    final http.Response response;
    try {
      final streamed = await _http.send(request).timeout(limit);
      response = await http.Response.fromStream(streamed).timeout(limit);
    } on TimeoutException {
      throw const NetworkException(AppStrings.errorTimeout);
    } on http.ClientException {
      throw const NetworkException();
    }

    final status = response.statusCode;
    if (status >= 200 && status < 300) return response;

    switch (status) {
      case 401:
        if (auth && notifyUnauthorized) onUnauthorized?.call();
        throw const UnauthorizedException();
      case 422:
        final json = _tryDecode(response);
        throw ValidationException(
          _message(json) ?? AppStrings.errorValidation,
          _parseErrors(json?['errors']),
        );
      case 413:
        // Ditolak oleh pelayan web sebelum Laravel (disahkan: ~8 MB).
        throw const ServerException(413, AppStrings.errorPayloadTooLarge);
      case 429:
        final seconds = int.tryParse(response.headers['retry-after'] ?? '');
        throw TooManyRequestsException(
          seconds == null ? null : Duration(seconds: seconds),
        );
      default:
        // 404 Laravel memulangkan mesej teknikal Inggeris
        // ("No query results for model ..."), jadi guna mesej sendiri.
        final message = status >= 500
            ? AppStrings.errorServer
            : status == 404
            ? AppStrings.errorNotFound
            : _message(_tryDecode(response)) ?? AppStrings.errorGeneric;
        throw ServerException(status, message);
    }
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final json = _tryDecode(response);
    if (json == null) {
      throw ServerException(
        response.statusCode,
        AppStrings.errorUnexpectedResponse,
      );
    }
    return json;
  }

  static Map<String, dynamic>? _tryDecode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static String? _message(Map<String, dynamic>? json) {
    final message = json?['message'];
    return message is String && message.isNotEmpty ? message : null;
  }

  static Map<String, List<String>> _parseErrors(Object? raw) {
    if (raw is! Map) return const {};
    return {
      for (final entry in raw.entries)
        entry.key.toString(): switch (entry.value) {
          final List<dynamic> list => list.map((e) => e.toString()).toList(),
          final Object value => [value.toString()],
          null => const <String>[],
        },
    };
  }
}
