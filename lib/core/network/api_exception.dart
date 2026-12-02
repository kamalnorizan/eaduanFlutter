import '../constants/app_strings.dart';

/// Ralat daripada lapisan API. [message] sedia dipaparkan kepada pengguna.
sealed class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Tiada sambungan, DNS gagal, atau permintaan tamat masa.
class NetworkException extends ApiException {
  const NetworkException([super.message = AppStrings.errorNetwork]);
}

/// HTTP 401: token tiada, tamat atau telah dibatalkan.
class UnauthorizedException extends ApiException {
  const UnauthorizedException([super.message = AppStrings.errorUnauthorized]);
}

/// HTTP 422. Struktur disahkan:
/// `{"message": "...", "errors": {"email": ["..."]}}`
class ValidationException extends ApiException {
  const ValidationException(super.message, this.errors);

  final Map<String, List<String>> errors;

  String? firstError(String field) {
    final list = errors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }
}

/// HTTP 429. [retryAfter] diambil daripada pengepala `Retry-After` jika ada.
class TooManyRequestsException extends ApiException {
  TooManyRequestsException(this.retryAfter)
    : super(
        retryAfter == null
            ? AppStrings.errorTooManyRequests
            : AppStrings.errorTooManyRequestsRetry(retryAfter.inSeconds),
      );

  final Duration? retryAfter;
}

/// Status lain (403, 404, 5xx) atau respons yang tidak dijangka.
class ServerException extends ApiException {
  const ServerException(
    this.statusCode, [
    super.message = AppStrings.errorGeneric,
  ]);

  final int? statusCode;
}
