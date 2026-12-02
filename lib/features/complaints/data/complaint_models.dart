import '../../../core/constants/app_strings.dart';

// Model berdasarkan respons sebenar https://aduan.akaun2u.my (disahkan
// 2026-12-02). Medan yang boleh null dalam data sebenar: `location`.

/// Status aduan. Label dipaparkan daripada [AppStrings] dan bukan
/// `status_label` API (API memulangkan "Dalam Proses" untuk in_progress).
enum ComplaintStatus {
  newStatus('new', AppStrings.statusNew),
  inProgress('in_progress', AppStrings.statusInProgress),
  resolved('resolved', AppStrings.statusResolved);

  const ComplaintStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ComplaintStatus fromApi(Object? value) => values.firstWhere(
    (s) => s.apiValue == value,
    orElse: () => ComplaintStatus.newStatus,
  );
}

/// `GET /categories` -> `{"data": [{"uuid","name","description"}]}`.
class ComplaintCategory {
  const ComplaintCategory({
    required this.uuid,
    required this.name,
    this.description,
  });

  factory ComplaintCategory.fromJson(Map<String, dynamic> json) =>
      ComplaintCategory(
        uuid: _string(json, 'uuid'),
        name: _string(json, 'name'),
        description: json['description'] as String?,
      );

  final String uuid;
  final String name;
  final String? description;

  @override
  bool operator ==(Object other) =>
      other is ComplaintCategory && other.uuid == uuid;

  @override
  int get hashCode => uuid.hashCode;
}

/// Item senarai `GET /complaints`.
class ComplaintSummary {
  const ComplaintSummary({
    required this.uuid,
    required this.title,
    required this.description,
    required this.status,
    required this.createdAt,
    this.location,
    this.category,
    this.imagesCount = 0,
    this.updatedAt,
  });

  factory ComplaintSummary.fromJson(Map<String, dynamic> json) =>
      ComplaintSummary(
        uuid: _string(json, 'uuid'),
        title: _string(json, 'title'),
        description: json['description'] as String? ?? '',
        location: _nonEmpty(json['location']),
        status: ComplaintStatus.fromApi(json['status']),
        category: _category(json['category']),
        imagesCount: (json['images_count'] as num?)?.toInt() ?? 0,
        createdAt: _date(json['created_at']) ?? DateTime.now(),
        updatedAt: _date(json['updated_at']),
      );

  final String uuid;
  final String title;
  final String description;
  final String? location;
  final ComplaintStatus status;
  final ComplaintCategory? category;
  final int imagesCount;
  final DateTime createdAt;
  final DateTime? updatedAt;
}

/// `GET /complaints/{uuid}` -> `{"data": {...summary, images, responses}}`.
class ComplaintDetail extends ComplaintSummary {
  const ComplaintDetail({
    required super.uuid,
    required super.title,
    required super.description,
    required super.status,
    required super.createdAt,
    super.location,
    super.category,
    super.updatedAt,
    this.images = const [],
    this.responses = const [],
  }) : super(imagesCount: images.length);

  factory ComplaintDetail.fromJson(Map<String, dynamic> json) {
    final summary = ComplaintSummary.fromJson(json);
    return ComplaintDetail(
      uuid: summary.uuid,
      title: summary.title,
      description: summary.description,
      location: summary.location,
      status: summary.status,
      category: summary.category,
      createdAt: summary.createdAt,
      updatedAt: summary.updatedAt,
      images: _list(json['images'], ComplaintImage.fromJson),
      responses: _list(json['responses'], ComplaintResponse.fromJson),
    );
  }

  final List<ComplaintImage> images;
  final List<ComplaintResponse> responses;
}

/// Gambar dengan URL bertandatangan (sah 30 minit, tidak perlu token).
class ComplaintImage {
  const ComplaintImage({required this.uuid, required this.url, this.expiresAt});

  factory ComplaintImage.fromJson(Map<String, dynamic> json) => ComplaintImage(
    uuid: _string(json, 'uuid'),
    url: _string(json, 'url'),
    expiresAt: _date(json['url_expires_at']),
  );

  final String uuid;
  final String url;
  final DateTime? expiresAt;
}

/// Respons pada aduan: `{"uuid","message","responder_name","created_at"}`.
class ComplaintResponse {
  const ComplaintResponse({
    required this.uuid,
    required this.message,
    required this.responderName,
    this.createdAt,
  });

  factory ComplaintResponse.fromJson(Map<String, dynamic> json) =>
      ComplaintResponse(
        uuid: _string(json, 'uuid'),
        message: json['message'] as String? ?? '',
        responderName: json['responder_name'] as String? ?? '',
        createdAt: _date(json['created_at']),
      );

  final String uuid;
  final String message;
  final String responderName;
  final DateTime? createdAt;
}

/// Gambar yang akan dimuat naik.
class ImageUpload {
  const ImageUpload({required this.bytes, required this.filename});

  final List<int> bytes;
  final String filename;
}

/// Metadata pagination Laravel: `meta.current_page`, `last_page`,
/// `per_page`, `total`.
class PageMeta {
  const PageMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  factory PageMeta.fromJson(Map<String, dynamic> json) => PageMeta(
    currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
    lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
    perPage: (json['per_page'] as num?)?.toInt() ?? 10,
    total: (json['total'] as num?)?.toInt() ?? 0,
  );

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasMore => currentPage < lastPage;
}

class ComplaintPage {
  const ComplaintPage({required this.items, required this.meta});

  final List<ComplaintSummary> items;
  final PageMeta meta;
}

/// Kiraan daripada `meta.total` bagi setiap penapis status.
class ComplaintCounts {
  const ComplaintCounts({
    required this.total,
    required this.newCount,
    required this.inProgress,
    required this.resolved,
  });

  final int total;
  final int newCount;
  final int inProgress;
  final int resolved;
}

String _string(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Medan "$key" tiada atau bukan teks');
}

String? _nonEmpty(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

ComplaintCategory? _category(Object? value) =>
    value is Map<String, dynamic> ? ComplaintCategory.fromJson(value) : null;

List<T> _list<T>(Object? value, T Function(Map<String, dynamic>) parse) =>
    value is List
    ? value.whereType<Map<String, dynamic>>().map(parse).toList()
    : <T>[];
