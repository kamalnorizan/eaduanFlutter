import 'package:flutter/foundation.dart' show ValueNotifier;

import '../../../core/config/api_paths.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'complaint_models.dart';

class ComplaintsRepository {
  ComplaintsRepository(this._api);

  final ApiClient _api;
  List<ComplaintCategory>? _categoriesCache;

  static const int defaultPerPage = 10;
  static const int maxPerPage = 50; // had pelayan (disahkan)

  /// `GET /api/v1/complaints` — aduan pengguna semasa, terkini dahulu.
  Future<ComplaintPage> list({
    int page = 1,
    int perPage = defaultPerPage,
    ComplaintStatus? status,
    String? categoryUuid,
    String? search,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'per_page': '${perPage.clamp(1, maxPerPage)}',
      if (status != null) 'status': status.apiValue,
      'category': ?categoryUuid,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final json = await _api.getJson(ApiPaths.complaints, query: query);
    return _parse(() {
      final data = json['data'];
      final meta = json['meta'];
      if (data is! List || meta is! Map<String, dynamic>) {
        throw const FormatException('data/meta tiada');
      }
      return ComplaintPage(
        items: data
            .whereType<Map<String, dynamic>>()
            .map(ComplaintSummary.fromJson)
            .toList(),
        meta: PageMeta.fromJson(meta),
      );
    });
  }

  /// `GET /api/v1/complaints/{uuid}`. 404 jika bukan milik pengguna.
  Future<ComplaintDetail> detail(String uuid) async {
    final Map<String, dynamic> json;
    try {
      json = await _api.getJson(ApiPaths.complaint(uuid));
    } on ServerException catch (e) {
      if (e.statusCode == 404) {
        throw const ServerException(404, AppStrings.complaintNotFound);
      }
      rethrow;
    }
    return _parse(() {
      final data = json['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('data tiada');
      }
      return ComplaintDetail.fromJson(data);
    });
  }

  /// `GET /api/v1/categories` — disimpan dalam memori selepas berjaya.
  Future<List<ComplaintCategory>> categories({bool refresh = false}) async {
    if (!refresh && _categoriesCache != null) return _categoriesCache!;
    final json = await _api.getJson(ApiPaths.categories);
    final result = _parse(() {
      final data = json['data'];
      if (data is! List) throw const FormatException('data tiada');
      return data
          .whereType<Map<String, dynamic>>()
          .map(ComplaintCategory.fromJson)
          .toList();
    });
    return _categoriesCache = result;
  }

  /// Kiraan disahkan melalui `meta.total` (per_page=1) bagi setiap status.
  Future<ComplaintCounts> counts() async {
    Future<int> totalFor(ComplaintStatus? status) async =>
        (await list(perPage: 1, status: status)).meta.total;

    final results = await Future.wait([
      totalFor(null),
      totalFor(ComplaintStatus.newStatus),
      totalFor(ComplaintStatus.inProgress),
      totalFor(ComplaintStatus.resolved),
    ]);
    return ComplaintCounts(
      total: results[0],
      newCount: results[1],
      inProgress: results[2],
      resolved: results[3],
    );
  }

  /// `POST /api/v1/complaints` — disahkan: 201 `{"data": {...butiran}}`.
  /// `location` hanya dihantar jika diisi.
  Future<ComplaintDetail> create({
    required String categoryUuid,
    required String title,
    required String description,
    String? location,
  }) async {
    final trimmedLocation = location?.trim();
    final json = await _api.postJson(
      ApiPaths.complaints,
      body: {
        'category_uuid': categoryUuid,
        'title': title.trim(),
        'description': description.trim(),
        if (trimmedLocation != null && trimmedLocation.isNotEmpty)
          'location': trimmedLocation,
      },
    );
    final created = _parse(() {
      final data = json['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('data tiada');
      }
      return ComplaintDetail.fromJson(data);
    });
    notifyChanged();
    return created;
  }

  /// `PATCH /api/v1/complaints/{uuid}` — hantar hanya medan yang berubah.
  /// Disahkan: 200 `{"data": {...butiran}}`; 422 per medan (tajuk wajib,
  /// maks 255; lokasi maks 255; `null` mengosongkan lokasi); 403 jika status
  /// bukan lagi `new`.
  Future<ComplaintDetail> update(
    String uuid, {
    String? title,
    bool updateLocation = false,
    String? location,
  }) async {
    final trimmedLocation = location?.trim();
    final Map<String, dynamic> json;
    try {
      json = await _api.patchJson(
        ApiPaths.complaint(uuid),
        body: {
          if (title != null) 'title': title.trim(),
          if (updateLocation)
            'location': (trimmedLocation == null || trimmedLocation.isEmpty)
                ? null
                : trimmedLocation,
        },
      );
    } on ServerException catch (e) {
      throw switch (e.statusCode) {
        403 => const ServerException(403, AppStrings.complaintLocked),
        404 => const ServerException(404, AppStrings.complaintNotFound),
        _ => e,
      };
    }
    final updated = _parse(() {
      final data = json['data'];
      if (data is! Map<String, dynamic>) {
        throw const FormatException('data tiada');
      }
      return ComplaintDetail.fromJson(data);
    });
    notifyChanged();
    return updated;
  }

  /// `POST /api/v1/complaints/{uuid}/images` — disahkan:
  /// `multipart/form-data`, medan `images[]` (JPG/PNG/WebP, maks 2 MB setiap
  /// satu, maks 3 setiap permintaan). 201 `{"data": [semua gambar aduan]}`.
  Future<List<ComplaintImage>> uploadImages(
    String complaintUuid,
    List<ImageUpload> images,
  ) async {
    final json = await _api.postMultipart(
      ApiPaths.complaintImages(complaintUuid),
      files: [
        for (final image in images)
          MultipartUpload(
            field: 'images[]',
            bytes: image.bytes,
            filename: image.filename,
          ),
      ],
    );
    return _parse(() {
      final data = json['data'];
      if (data is! List) throw const FormatException('data tiada');
      return data
          .whereType<Map<String, dynamic>>()
          .map(ComplaintImage.fromJson)
          .toList();
    });
  }

  /// Bertambah setiap kali data aduan berubah (cth. aduan baharu); skrin
  /// Papan Pemuka dan Aduan Saya mendengar untuk memuat semula.
  final ValueNotifier<int> revision = ValueNotifier(0);

  void notifyChanged() => revision.value++;

  void clearCache() => _categoriesCache = null;

  static T _parse<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const ServerException(200, AppStrings.errorUnexpectedResponse);
    } on TypeError {
      throw const ServerException(200, AppStrings.errorUnexpectedResponse);
    }
  }
}
