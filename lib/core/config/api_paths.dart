/// Laluan API mengikut spesifikasi AduanAPI.json.
/// Semua laluan bermula dengan `/api/v1` dan digabungkan dengan
/// `AppConfig.baseUrl` melalui `AppConfig.apiUri`.
abstract final class ApiPaths {
  static const String _v1 = '/api/v1';

  // Auth
  static const String register = '$_v1/register';
  static const String login = '$_v1/login';
  static const String me = '$_v1/me';
  static const String logout = '$_v1/logout';

  // Kategori
  static const String categories = '$_v1/categories';

  // Aduan
  static const String complaints = '$_v1/complaints';
  static String complaint(String complaintUuid) => '$complaints/$complaintUuid';

  // Gambar aduan
  static String complaintImages(String complaintUuid) =>
      '${complaint(complaintUuid)}/images';
  static String complaintImage(String complaintUuid, String imageUuid) =>
      '${complaintImages(complaintUuid)}/$imageUuid';
}
