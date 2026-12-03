import 'dart:convert';
import 'dart:typed_data';

import 'package:eaduan/app.dart';
import 'package:eaduan/core/network/api_client.dart';
import 'package:eaduan/core/storage/token_storage.dart';
import 'package:eaduan/features/auth/data/auth_repository.dart';
import 'package:eaduan/features/auth/session_controller.dart';
import 'package:eaduan/features/complaints/data/complaints_repository.dart';
import 'package:eaduan/features/complaints/new_complaint/geo_camera.dart';
import 'package:eaduan/features/complaints/new_complaint/photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Contoh respons yang disalin daripada pelayan sebenar
/// (https://aduan.akaun2u.my, akaun user@example.com, 2026-12-02).
abstract final class Fixtures {
  static const token = '1|token-ujian';

  static const user = {
    'uuid': '01a23493-ee41-72f9-bcb7-af29f673b921',
    'name': 'Pengguna',
    'email': 'user@example.com',
    'role': 'user',
    'created_at': '2026-12-02T02:27:19+00:00',
  };

  static const login = {'data': user, 'token': token, 'token_type': 'Bearer'};
  static const me = {'data': user};
  static const unauthenticated = {'message': 'Unauthenticated.'};

  static const loginInvalid = {
    'message': 'Emel atau kata laluan tidak sah.',
    'errors': {
      'email': ['Emel atau kata laluan tidak sah.'],
    },
  };

  static const categories = [
    {
      'uuid': '01a23492-3607-7e14-9758-d6383299b6bd',
      'name': 'Bekalan Air',
      'description': 'Gangguan bekalan air atau paip bocor.',
    },
    {
      'uuid': '01a23492-35ef-7516-a9c6-583c11f5e3dd',
      'name': 'Lampu Jalan',
      'description': 'Lampu jalan tidak berfungsi atau rosak.',
    },
    {
      'uuid': '01a23492-35f6-7f6c-a6ec-471b82db4f3f',
      'name': 'Sampah dan Kebersihan',
      'description': 'Kutipan sampah, pembuangan haram dan kebersihan kawasan.',
    },
  ];

  /// Butiran sebenar (aduan resolved, 1 gambar, 3 respons).
  static const detail = {
    'uuid': 'aduan-1',
    'title': 'Sampah tidak dikutip di Kawasan Perindustrian Ringan',
    'description':
        'Sampah di Kawasan Perindustrian Ringan sudah seminggu tidak dikutip.',
    'location': 'Lorong 10, Kawasan Perindustrian Ringan',
    'status': 'resolved',
    'status_label': 'Selesai',
    'category': {
      'uuid': '01a23492-35f6-7f6c-a6ec-471b82db4f3f',
      'name': 'Sampah dan Kebersihan',
      'description': 'Kutipan sampah, pembuangan haram dan kebersihan kawasan.',
    },
    'images': [
      {
        'uuid': '01a23494-0667-7a28-9815-37b57c143970',
        'url':
            'https://aduan.akaun2u.my/api/v1/complaints/aduan-1/images/01a23494-0667-7a28-9815-37b57c143970?expires=1796196667&signature=abc',
        'url_expires_at': '2026-12-02T07:31:07+00:00',
        'created_at': '2026-11-22T09:28:53+00:00',
      },
    ],
    'responses': [
      {
        'uuid': 'r1',
        'message':
            'Terima kasih atas aduan tuan/puan. Aduan ini telah diterima dan akan disemak oleh pegawai bertugas.',
        'responder_name': 'Admin',
        'created_at': '2026-11-22T11:49:53+00:00',
      },
      {
        'uuid': 'r2',
        'message':
            'Sudah beberapa hari berlalu, adakah terdapat sebarang perkembangan?',
        'responder_name': 'Pengguna',
        'created_at': '2026-11-22T19:57:53+00:00',
      },
      {
        'uuid': 'r3',
        'message':
            'Masalah yang diadukan telah diselesaikan dan disahkan oleh pegawai kami. Aduan ini ditutup.',
        'responder_name': 'Admin',
        'created_at': '2026-11-23T12:29:53+00:00',
      },
    ],
    'created_at': '2026-11-22T09:28:53+00:00',
    'updated_at': '2026-11-22T09:28:53+00:00',
  };

  static const registerInvalid = {
    'message': 'Sila masukkan nama. (and 3 more errors)',
    'errors': {
      'name': ['Sila masukkan nama.'],
      'email': ['Alamat emel ini telah digunakan.'],
      'password': [
        'Pengesahan kata laluan tidak sepadan.',
        'Kata laluan mestilah sekurang-kurangnya 8 aksara.',
      ],
    },
  };
}

/// Pelayan aduan palsu yang meniru tingkah laku sebenar yang disahkan:
/// penapis `status`/`category`/`search` (separa, tajuk), pagination Laravel
/// (`per_page` maks 50, `meta.total`), 404 untuk aduan yang tiada.
class FakeBackend {
  FakeBackend(this.complaints, {Map<String, Map<String, dynamic>>? details})
    : details = details ?? {};

  /// 23 aduan: status bergilir, kategori bergilir, sebahagian tanpa lokasi.
  factory FakeBackend.sample() {
    const statuses = ['new', 'in_progress', 'resolved'];
    final complaints = [
      for (var i = 1; i <= 23; i++)
        {
          'uuid': 'aduan-$i',
          'title': i.isEven
              ? 'Lampu jalan rosak $i'
              : 'Sampah tidak dikutip $i',
          'description': 'Keterangan aduan $i.',
          'location': i % 5 == 0 ? null : 'Lorong $i, Taman Ujian',
          'status': statuses[i % 3],
          'status_label': ['Baharu', 'Dalam Proses', 'Selesai'][i % 3],
          'category': Fixtures.categories[i % Fixtures.categories.length],
          'images_count': 1,
          'created_at': DateTime.utc(2026, 11, 30 - i).toIso8601String(),
          'updated_at': DateTime.utc(2026, 11, 30 - i).toIso8601String(),
        },
    ];
    return FakeBackend(complaints, details: {'aduan-1': Fixtures.detail});
  }

  static final FakeBackend shared = FakeBackend.sample();

  final List<Map<String, dynamic>> complaints;
  final Map<String, Map<String, dynamic>> details;

  /// Muat naik ke-N (bermula 1) yang patut gagal dengan 500.
  final Set<int> failUploadAttempts = {};
  int uploadAttempts = 0;

  /// Nama fail yang berjaya dimuat naik, mengikut UUID aduan.
  final Map<String, List<String>> uploadedFiles = {};
  int _created = 0;

  Future<http.Response> handle(http.Request r) async {
    final path = r.url.path;
    if (path == '/api/v1/me') return jsonResponse(Fixtures.me);
    if (path == '/api/v1/categories') {
      return jsonResponse({'data': Fixtures.categories});
    }
    if (path == '/api/v1/complaints') {
      return r.method == 'POST' ? _create(r) : _list(r.url.queryParameters);
    }
    final images = RegExp(
      r'^/api/v1/complaints/([^/]+)/images$',
    ).firstMatch(path);
    if (images != null && r.method == 'POST') {
      return _upload(images.group(1)!, r);
    }
    final match = RegExp(r'^/api/v1/complaints/([^/]+)$').firstMatch(path);
    if (match != null && r.method == 'PATCH') {
      return _patch(match.group(1)!, r);
    }
    if (match != null) {
      final uuid = match.group(1)!;
      final detail = details[uuid];
      if (detail != null) return jsonResponse({'data': detail});
      final summary = complaints.where((c) => c['uuid'] == uuid).firstOrNull;
      if (summary == null) {
        return jsonResponse({
          'message':
              'No query results for model [App\\Models\\Complaint] $uuid',
        }, 404);
      }
      return jsonResponse({
        'data': {...summary, 'images': [], 'responses': []},
      });
    }
    throw StateError('Laluan tidak dijangka: ${r.url}');
  }

  /// Tukar status aduan (cth. pentadbir mengambil tindakan).
  void setStatus(String uuid, String status) {
    final summary = complaints.firstWhere((c) => c['uuid'] == uuid);
    summary['status'] = status;
    details[uuid]?['status'] = status;
  }

  /// Meniru `PATCH /complaints/{uuid}` sebenar (mesej disalin daripada
  /// respons pelayan): 403 jika bukan `new`; 422 tajuk wajib/maks 255,
  /// lokasi maks 255; `location: null` mengosongkan lokasi.
  http.Response _patch(String uuid, http.Request r) {
    final summary = complaints.where((c) => c['uuid'] == uuid).firstOrNull;
    if (summary == null) {
      return jsonResponse({'message': 'No query results'}, 404);
    }
    if (summary['status'] != 'new') {
      return jsonResponse({
        'message':
            'Aduan yang sedang diproses atau telah selesai tidak boleh dikemaskini.',
      }, 403);
    }
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    final errors = <String, List<String>>{};
    if (body.containsKey('title')) {
      final title = body['title'] as String?;
      if (title == null || title.isEmpty) {
        errors['title'] = ['Sila masukkan tajuk aduan.'];
      } else if (title.length > 255) {
        errors['title'] = ['Tajuk aduan tidak boleh melebihi 255 aksara.'];
      }
    }
    if (((body['location'] as String?) ?? '').length > 255) {
      errors['location'] = ['Lokasi tidak boleh melebihi 255 aksara.'];
    }
    if (errors.isNotEmpty) {
      return jsonResponse({
        'message': errors.values.first.first,
        'errors': errors,
      }, 422);
    }
    if (body.containsKey('title')) summary['title'] = body['title'];
    if (body.containsKey('location')) {
      final location = body['location'] as String?;
      summary['location'] = (location == null || location.isEmpty)
          ? null
          : location;
    }
    final detail = details[uuid] ??= {
      ...summary,
      'images': <Object>[],
      'responses': <Object>[],
    };
    detail
      ..['title'] = summary['title']
      ..['location'] = summary['location'];
    return jsonResponse({'data': detail});
  }

  /// Meniru validasi sebenar `POST /complaints` (mesej disalin daripada
  /// respons 422 pelayan) dan respons 201 `{"data": {...butiran}}`.
  http.Response _create(http.Request r) {
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    final errors = <String, List<String>>{};
    final category = Fixtures.categories
        .where((c) => c['uuid'] == body['category_uuid'])
        .firstOrNull;
    if (body['category_uuid'] == null) {
      errors['category_uuid'] = ['Sila pilih kategori.'];
    } else if (category == null) {
      errors['category_uuid'] = ['Kategori yang dipilih tidak wujud.'];
    }
    if ((body['title'] as String? ?? '').isEmpty) {
      errors['title'] = ['Sila masukkan tajuk aduan.'];
    } else if ((body['title'] as String).length > 255) {
      errors['title'] = ['Tajuk aduan tidak boleh melebihi 255 aksara.'];
    }
    if ((body['description'] as String? ?? '').isEmpty) {
      errors['description'] = ['Sila masukkan butiran aduan.'];
    }
    if (errors.isNotEmpty) {
      return jsonResponse({
        'message': errors.values.first.first,
        'errors': errors,
      }, 422);
    }
    final uuid = 'baru-${++_created}';
    final now = DateTime.utc(2026, 12, 2, 8).toIso8601String();
    final summary = <String, dynamic>{
      'uuid': uuid,
      'title': body['title'],
      'description': body['description'],
      'location': body['location'],
      'status': 'new',
      'status_label': 'Baharu',
      'category': category,
      'images_count': 0,
      'created_at': now,
      'updated_at': now,
    };
    complaints.insert(0, summary);
    details[uuid] = {...summary, 'images': <Object>[], 'responses': <Object>[]}
      ..remove('images_count');
    return jsonResponse({'data': details[uuid]!}, 201);
  }

  /// `multipart/form-data` dengan medan `images[]` (disahkan).
  http.Response _upload(String uuid, http.Request r) {
    uploadAttempts++;
    if (failUploadAttempts.contains(uploadAttempts)) {
      return jsonResponse({'message': 'Server Error'}, 500);
    }
    final body = latin1.decode(r.bodyBytes);
    final names = RegExp(
      r'name="images\[\]"; filename="([^"]+)"',
    ).allMatches(body).map((m) => m.group(1)!).toList();
    if (names.isEmpty) {
      return jsonResponse({
        'message': 'Sila pilih sekurang-kurangnya satu gambar.',
        'errors': {
          'images': ['Sila pilih sekurang-kurangnya satu gambar.'],
        },
      }, 422);
    }
    final stored = uploadedFiles.putIfAbsent(uuid, () => [])..addAll(names);
    return jsonResponse({
      'data': [
        for (var i = 0; i < stored.length; i++)
          {
            'uuid': '$uuid-img-$i',
            'url': 'https://aduan.akaun2u.my/api/v1/complaints/$uuid/images/$i',
            'url_expires_at': '2026-12-02T08:36:16+00:00',
            'created_at': '2026-12-02T08:06:16+00:00',
          },
      ],
    }, 201);
  }

  http.Response _list(Map<String, String> q) {
    var items = complaints.where((c) {
      final status = q['status'];
      final category = q['category'];
      final search = q['search']?.toLowerCase();
      if (status != null && c['status'] != status) return false;
      if (category != null &&
          (c['category'] as Map<String, dynamic>)['uuid'] != category) {
        return false;
      }
      if (search != null &&
          !(c['title'] as String).toLowerCase().contains(search)) {
        return false;
      }
      return true;
    }).toList();
    final perPage = (int.tryParse(q['per_page'] ?? '') ?? 10).clamp(1, 50);
    final page = int.tryParse(q['page'] ?? '') ?? 1;
    final total = items.length;
    final lastPage = total == 0 ? 1 : (total / perPage).ceil();
    items = items.skip((page - 1) * perPage).take(perPage).toList();
    return jsonResponse({
      'data': items,
      'links': {},
      'meta': {
        'current_page': page,
        'last_page': lastPage,
        'per_page': perPage,
        'total': total,
      },
    });
  }
}

/// Pengendali lalai: pelayan aduan palsu bersama.
Future<http.Response> backend(http.Request r) => FakeBackend.shared.handle(r);

http.Response jsonResponse(
  Object body, [
  int status = 200,
  Map<String, String> headers = const {},
]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json', ...headers},
);

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this.token]);

  String? token;

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String token) async => this.token = token;

  @override
  Future<void> delete() async => token = null;
}

/// Cari TextFormField di bawah label medan tertentu.
Finder fieldByLabel(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(TextFormField),
);

/// Footer berada dalam sliver yang dibina secara malas; tatal dahulu
/// sehingga kelihatan, kemudian ketik.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(finder);
}

/// Tatal ke butang (cth. hantar borang), ketik, dan pam satu bingkai.
Future<void> ensureVisibleAndTap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

typedef Handler = Future<http.Response> Function(http.Request request);

/// PNG 1x1 yang sah (pratonton Image.memory dalam ujian).
final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

PickedPhoto photo(String name, [Uint8List? bytes]) =>
    PickedPhoto(bytes: bytes ?? tinyPng, name: name);

/// Pemilih galeri palsu: memulangkan [gallery] yang ditetapkan.
class FakePhotoPicker implements PhotoPicker {
  List<PickedPhoto> gallery = [];
  final List<int> galleryLimits = [];

  @override
  Future<List<PickedPhoto>> pickFromGallery({required int limit}) async {
    galleryLimits.add(limit);
    return gallery;
  }
}

/// Kamera geo tag palsu: memulangkan [result] yang ditetapkan.
class FakeGeoCamera implements GeoCamera {
  GeoCaptureResult result = const GeoCaptureCancelled();
  int captures = 0;
  int locationSettingsOpened = 0;
  int appSettingsOpened = 0;

  @override
  Future<GeoCaptureResult> capture(BuildContext context) async {
    captures++;
    return result;
  }

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;
}

/// Menyambungkan EaduanApp kepada pelayan palsu.
class TestHarness {
  TestHarness({
    String? initialToken,
    Handler? handler,
    PhotoPicker? picker,
    GeoCamera? geoCamera,
  }) : storage = InMemoryTokenStorage(initialToken),
       photoPicker = picker ?? FakePhotoPicker(),
       geoCamera = geoCamera ?? FakeGeoCamera() {
    this.handler = handler ?? _unexpected;
    api = ApiClient(
      tokenProvider: storage.read,
      httpClient: MockClient((request) {
        requests.add(request);
        return this.handler(request);
      }),
    );
    repository = AuthRepository(api);
    complaints = ComplaintsRepository(api);
    session = SessionController(repository: repository, storage: storage);
    api.onUnauthorized = session.expire;
  }

  final InMemoryTokenStorage storage;
  final PhotoPicker photoPicker;
  final GeoCamera geoCamera;
  final List<http.Request> requests = [];
  late Handler handler;
  late final ApiClient api;
  late final AuthRepository repository;
  late final ComplaintsRepository complaints;
  late final SessionController session;

  static Future<http.Response> _unexpected(http.Request request) =>
      throw StateError('Permintaan tidak dijangka: ${request.url}');

  List<http.Request> requestsTo(String path) =>
      requests.where((r) => r.url.path == path).toList();

  /// Pam aplikasi dan pulihkan sesi (seperti main()).
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      EaduanApp(
        session: session,
        complaints: complaints,
        photoPicker: photoPicker,
        geoCamera: geoCamera,
      ),
    );
    await session.restore();
    await tester.pumpAndSettle();
  }
}
