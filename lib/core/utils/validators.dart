import '../constants/app_strings.dart';

/// Validator borang. Setiap fungsi memulangkan mesej ralat Bahasa Melayu,
/// atau `null` jika nilai sah.
abstract final class Validators {
  static const int passwordMinLength = 8;
  static const int nameMaxLength = 255;

  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? name(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return AppStrings.validationNameRequired;
    if (v.length > nameMaxLength) return AppStrings.validationNameTooLong;
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return AppStrings.validationEmailRequired;
    if (!_emailPattern.hasMatch(v)) return AppStrings.validationEmailInvalid;
    return null;
  }

  /// Untuk Log Masuk: wajib diisi sahaja.
  static String? passwordRequired(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.validationPasswordRequired;
    }
    return null;
  }

  /// Untuk Daftar: wajib dan minimum [passwordMinLength] aksara.
  static String? newPassword(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.validationPasswordRequired;
    }
    if (value.length < passwordMinLength) {
      return AppStrings.validationPasswordTooShort;
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return AppStrings.validationConfirmRequired;
    }
    if (value != password) return AppStrings.validationConfirmMismatch;
    return null;
  }
}
