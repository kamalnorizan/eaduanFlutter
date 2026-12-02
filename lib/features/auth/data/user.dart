/// Pengguna. Struktur disahkan daripada `POST /login` dan `GET /me`:
/// `{"uuid","name","email","role","created_at"}`.
class User {
  const User({
    required this.uuid,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    final uuid = json['uuid'];
    final name = json['name'];
    final email = json['email'];
    if (uuid is! String || name is! String || email is! String) {
      throw const FormatException('Medan pengguna tidak lengkap');
    }
    final createdAt = json['created_at'];
    return User(
      uuid: uuid,
      name: name,
      email: email,
      role: json['role'] is String ? json['role'] as String : 'user',
      createdAt: createdAt is String ? DateTime.tryParse(createdAt) : null,
    );
  }

  final String uuid;
  final String name;
  final String email;
  final String role;
  final DateTime? createdAt;

  /// Huruf awal untuk avatar, cth. "Ahmad Faizal" -> "AF".
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return letters.isEmpty ? '?' : letters;
  }
}

/// Hasil login/register: `{"data": User, "token": "...", "token_type": "Bearer"}`.
class AuthResult {
  const AuthResult({required this.user, required this.token});

  final User? user;
  final String? token;
}
