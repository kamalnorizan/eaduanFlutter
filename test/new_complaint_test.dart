import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:eaduan/core/constants/app_strings.dart';
import 'package:eaduan/features/complaints/data/complaints_repository.dart';
import 'package:eaduan/features/complaints/new_complaint/geo_camera.dart';
import 'package:eaduan/features/complaints/new_complaint/new_complaint_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:eaduan/core/network/api_client.dart';

import 'helpers/test_harness.dart';

const _lampuJalan = '01a23492-35ef-7516-a9c6-583c11f5e3dd';

class _Setup {
  _Setup(this.harness, this.backend, this.picker, this.camera);
  final TestHarness harness;
  final FakeBackend backend;
  final FakePhotoPicker picker;
  final FakeGeoCamera camera;

  List<http.Request> get creates => harness.requests
      .where((r) => r.method == 'POST' && r.url.path == '/api/v1/complaints')
      .toList();
  List<http.Request> get uploads =>
      harness.requests.where((r) => r.url.path.endsWith('/images')).toList();
}

/// Log masuk dengan pelayan palsu baharu (data boleh diubah), saiz telefon.
Future<_Setup> _open(
  WidgetTester tester, {
  Future<http.Response> Function(http.Request, FakeBackend)? intercept,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final backend = FakeBackend.sample();
  final picker = FakePhotoPicker();
  final camera = FakeGeoCamera();
  final harness = TestHarness(
    initialToken: Fixtures.token,
    picker: picker,
    geoCamera: camera,
    handler: (r) =>
        intercept != null ? intercept(r, backend) : backend.handle(r),
  );
  await harness.pumpApp(tester);
  await tester.tap(find.text(AppStrings.submitNewComplaint));
  await tester.pumpAndSettle();
  return _Setup(harness, backend, picker, camera);
}

Future<void> _takeGeoPhoto(WidgetTester tester) async {
  await ensureVisibleAndTap(tester, find.text(AppStrings.addImage));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.takePhoto));
  await tester.pumpAndSettle();
}

/// Snackbar terapung boleh menutup butang Hantar; tunggu ia hilang (4 s).
Future<void> _waitSnackBarGone(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Future<void> _chooseCategory(WidgetTester tester, String name) async {
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Future<void> _fill(WidgetTester tester, {String location = ''}) async {
  await _chooseCategory(tester, 'Lampu Jalan');
  await tester.enterText(
    fieldByLabel(AppStrings.titleLabel),
    'Lampu jalan padam di Jalan Mawar',
  );
  await tester.enterText(
    fieldByLabel(AppStrings.descriptionLabel),
    'Sudah tiga malam lampu tidak menyala.',
  );
  if (location.isNotEmpty) {
    await tester.enterText(fieldByLabel(AppStrings.locationLabel), location);
  }
}

Future<void> _addFromGallery(WidgetTester tester) async {
  await ensureVisibleAndTap(tester, find.text(AppStrings.addImage));
  await tester.pumpAndSettle();
  await tester.tap(find.text(AppStrings.chooseFromGallery));
  await tester.pumpAndSettle();
}

Finder get _submit =>
    find.widgetWithText(FilledButton, AppStrings.submitComplaint);

String _multipart(http.Request r) => latin1.decode(r.bodyBytes);

void main() {
  group('Borang', () {
    testWidgets('dibuka dari Papan Pemuka; kategori daripada /categories', (
      tester,
    ) async {
      final s = await _open(tester);
      expect(find.text(AppStrings.categoryLabel), findsOneWidget);
      expect(s.harness.requestsTo('/api/v1/categories'), hasLength(1));

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      for (final c in Fixtures.categories) {
        expect(find.text(c['name']!), findsWidgets);
      }
    });

    testWidgets('validasi tempatan: tiada permintaan dihantar', (tester) async {
      final s = await _open(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.validationCategoryRequired), findsOneWidget);
      expect(find.text(AppStrings.validationTitleRequired), findsOneWidget);
      expect(
        find.text(AppStrings.validationDescriptionRequired),
        findsOneWidget,
      );
      expect(s.creates, isEmpty);
    });

    testWidgets('422 pelayan dipaparkan di bawah medan', (tester) async {
      final s = await _open(
        tester,
        intercept: (r, b) async =>
            r.method == 'POST' && r.url.path == '/api/v1/complaints'
            ? jsonResponse({
                'message': 'Tajuk aduan tidak boleh melebihi 255 aksara.',
                'errors': {
                  'title': ['Tajuk aduan tidak boleh melebihi 255 aksara.'],
                  'location': ['Lokasi tidak boleh melebihi 255 aksara.'],
                },
              }, 422)
            : b.handle(r),
      );
      await _fill(tester, location: 'Jalan Mawar');
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      expect(
        find.text('Tajuk aduan tidak boleh melebihi 255 aksara.'),
        findsOneWidget,
      );
      expect(
        find.text('Lokasi tidak boleh melebihi 255 aksara.'),
        findsOneWidget,
      );
      expect(s.creates, hasLength(1));
      expect(find.text(AppStrings.complaintDetail), findsNothing);
    });
  });

  group('Gambar', () {
    testWidgets('pratonton, buang, had 3 dan had saiz/format', (tester) async {
      final s = await _open(tester);
      s.picker.gallery = [photo('a.png'), photo('b.jpg')];
      await _addFromGallery(tester);

      expect(find.byType(Image), findsNWidgets(2));
      expect(s.picker.galleryLimits.last, 3);

      // Buang satu sebelum menghantar.
      await tester.tap(find.byTooltip(AppStrings.removeImage).first);
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsOneWidget);

      // Format & saiz ditolak.
      s.picker.gallery = [
        photo('anim.gif'),
        photo('besar.jpg', Uint8List(NewComplaintController.maxBytes + 1)),
        photo('c.webp'),
      ];
      await _addFromGallery(tester);
      expect(s.picker.galleryLimits.last, 2);
      expect(find.byType(Image), findsNWidgets(2));
      expect(
        find.textContaining('anim.gif: format tidak disokong'),
        findsOneWidget,
      );
      expect(
        find.textContaining('besar.jpg: saiz melebihi 2 MB'),
        findsOneWidget,
      );

      // Isi sehingga 3 -> slot Tambah hilang.
      s.picker.gallery = [photo('d.png')];
      await _addFromGallery(tester);
      expect(find.byType(Image), findsNWidgets(3));
      expect(find.text(AppStrings.addImage), findsNothing);
    });
  });

  group('Ambil Gambar (geo tag)', () {
    testWidgets('berjaya: masuk ke pratonton, boleh dibuang', (tester) async {
      final s = await _open(tester);
      s.camera.result = GeoCaptureSuccess(photo('geo_1.jpg'));
      await _takeGeoPhoto(tester);

      expect(s.camera.captures, 1);
      expect(find.byType(Image), findsOneWidget);
      await tester.tap(find.byTooltip(AppStrings.removeImage));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('had keseluruhan 3: galeri + kamera', (tester) async {
      final s = await _open(tester);
      s.picker.gallery = [photo('a.png'), photo('b.png')];
      await _addFromGallery(tester);
      s.camera.result = GeoCaptureSuccess(photo('geo_1.jpg'));
      await _takeGeoPhoto(tester);

      expect(find.byType(Image), findsNWidgets(3));
      expect(find.text(AppStrings.addImage), findsNothing);
    });

    testWidgets('dibatalkan: tiada gambar, mesej dipaparkan', (tester) async {
      final s = await _open(tester);
      s.camera.result = const GeoCaptureCancelled();
      await _takeGeoPhoto(tester);

      expect(find.text(AppStrings.captureCancelled), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('GPS dimatikan: dialog membuka Tetapan Lokasi', (tester) async {
      final s = await _open(tester);
      s.camera.result = const GeoCaptureGpsDisabled();
      await _takeGeoPhoto(tester);

      expect(find.text(AppStrings.gpsDisabledTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.openLocationSettings));
      await tester.pumpAndSettle();
      expect(s.camera.locationSettingsOpened, 1);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('lokasi ditolak kekal: dialog membuka Tetapan aplikasi; '
        'Batal tidak membuka', (tester) async {
      final s = await _open(tester);
      s.camera.result = const GeoCaptureLocationDenied(permanently: true);
      await _takeGeoPhoto(tester);
      expect(find.text(AppStrings.locationPermissionTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.cancel));
      await tester.pumpAndSettle();
      expect(s.camera.appSettingsOpened, 0);

      await _takeGeoPhoto(tester);
      await tester.tap(find.text(AppStrings.openAppSettings));
      await tester.pumpAndSettle();
      expect(s.camera.appSettingsOpened, 1);
    });

    testWidgets('kamera ditolak kekal: dialog Tetapan', (tester) async {
      final s = await _open(tester);
      s.camera.result = const GeoCaptureCameraDenied(permanently: true);
      await _takeGeoPhoto(tester);
      expect(find.text(AppStrings.cameraPermissionTitle), findsOneWidget);
      await tester.tap(find.text(AppStrings.openAppSettings));
      await tester.pumpAndSettle();
      expect(s.camera.appSettingsOpened, 1);
    });

    testWidgets('kebenaran ditolak (sekali) & gagal: mesej sahaja', (
      tester,
    ) async {
      final s = await _open(tester);
      s.camera.result = const GeoCaptureLocationDenied(permanently: false);
      await _takeGeoPhoto(tester);
      expect(find.text(AppStrings.locationPermissionDenied), findsOneWidget);

      s.camera.result = const GeoCaptureCameraDenied(permanently: false);
      await _takeGeoPhoto(tester);
      expect(find.text(AppStrings.cameraPermissionDenied), findsOneWidget);

      s.camera.result = const GeoCaptureFailed();
      await _takeGeoPhoto(tester);
      expect(find.text(AppStrings.captureFailed), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('gambar geo dimuat naik selepas aduan dicipta', (tester) async {
      final s = await _open(tester);
      await _fill(tester);
      s.camera.result = GeoCaptureSuccess(photo('geo_123.jpg'));
      await _takeGeoPhoto(tester);
      await _waitSnackBarGone(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      expect(s.backend.uploadedFiles['baru-1'], ['geo_123.jpg']);
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    });
  });

  group('Hantar', () {
    testWidgets('berjaya: POST aduan, muat naik images[] dengan UUID, buka '
        'Butiran, refresh Papan Pemuka & Aduan Saya', (tester) async {
      final s = await _open(tester);

      // Buka tab Aduan dahulu supaya senarainya sudah dimuat.
      await tester.tap(find.byTooltip(AppStrings.back));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(AppStrings.navComplaints),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(AppStrings.navHome),
        ),
      );
      await tester.pumpAndSettle();
      final listLoadsBefore = s.harness
          .requestsTo('/api/v1/complaints')
          .where((r) => r.url.queryParameters['per_page'] == '10')
          .length;
      final recentLoadsBefore = s.harness
          .requestsTo('/api/v1/complaints')
          .where((r) => r.url.queryParameters['per_page'] == '3')
          .length;

      await tester.tap(find.text(AppStrings.submitNewComplaint));
      await tester.pumpAndSettle();
      await _fill(tester);
      s.picker.gallery = [photo('a.png'), photo('b.png')];
      await _addFromGallery(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      // POST /complaints: tanpa location kerana kosong.
      expect(jsonDecode(s.creates.single.body), {
        'category_uuid': _lampuJalan,
        'title': 'Lampu jalan padam di Jalan Mawar',
        'description': 'Sudah tiga malam lampu tidak menyala.',
      });

      // Satu gambar setiap permintaan, multipart images[], UUID respons.
      expect(s.uploads, hasLength(2));
      for (final u in s.uploads) {
        expect(u.url.path, '/api/v1/complaints/baru-1/images');
        expect(u.headers['content-type'], startsWith('multipart/form-data'));
        expect(_multipart(u), contains('name="images[]"'));
      }
      expect(s.backend.uploadedFiles['baru-1'], ['a.png', 'b.png']);

      // Butiran Aduan dibuka.
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
      expect(s.harness.requestsTo('/api/v1/complaints/baru-1'), hasLength(1));
      expect(find.text('Lampu jalan padam di Jalan Mawar'), findsOneWidget);
      expect(find.text(AppStrings.complaintCreatedSuccess), findsOneWidget);

      // Papan Pemuka & Aduan Saya dimuat semula.
      final recentLoadsAfter = s.harness
          .requestsTo('/api/v1/complaints')
          .where((r) => r.url.queryParameters['per_page'] == '3')
          .length;
      final listLoadsAfter = s.harness
          .requestsTo('/api/v1/complaints')
          .where((r) => r.url.queryParameters['per_page'] == '10')
          .length;
      expect(recentLoadsAfter, greaterThan(recentLoadsBefore));
      expect(listLoadsAfter, greaterThan(listLoadsBefore));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Lampu jalan padam di Jalan Mawar'), findsOneWidget);
      expect(find.text('24'), findsOneWidget); // jumlah 23 -> 24
    });

    testWidgets('lokasi dihantar jika diisi; tanpa gambar terus ke Butiran', (
      tester,
    ) async {
      final s = await _open(tester);
      await _fill(tester, location: '  Jalan Mawar 3  ');
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      expect(
        (jsonDecode(s.creates.single.body) as Map)['location'],
        'Jalan Mawar 3',
      );
      expect(s.uploads, isEmpty);
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    });

    testWidgets('"Sedang Diproses": butang dinyahaktifkan, tiada hantar '
        'berganda', (tester) async {
      final hold = Completer<void>();
      final s = await _open(
        tester,
        intercept: (r, b) async {
          if (r.method == 'POST' && r.url.path == '/api/v1/complaints') {
            await hold.future;
          }
          return b.handle(r);
        },
      );
      await _fill(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pump();

      expect(find.text(AppStrings.processing), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.ancestor(
          of: find.text(AppStrings.processing),
          matching: find.byType(FilledButton),
        ),
      );
      expect(button.onPressed, isNull);
      await tester.tap(find.text(AppStrings.processing), warnIfMissed: false);
      await tester.pump();
      expect(s.creates, hasLength(1));

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    });

    testWidgets('muat naik gagal: aduan sudah dihantar, Cuba Semula guna UUID '
        'sama untuk gambar yang belum berjaya', (tester) async {
      final s = await _open(tester);
      s.backend.failUploadAttempts.add(2); // gambar kedua gagal
      await _fill(tester);
      s.picker.gallery = [photo('a.png'), photo('b.png'), photo('c.png')];
      await _addFromGallery(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.complaintSubmitted), findsOneWidget);
      expect(find.text(AppStrings.uploadsPending(2, 3)), findsOneWidget);
      expect(find.text(AppStrings.errorServer), findsOneWidget);
      expect(find.text(AppStrings.complaintDetail), findsNothing);
      // Gambar tidak boleh dibuang / ditambah selepas aduan dicipta.
      expect(find.byTooltip(AppStrings.removeImage), findsNothing);
      expect(s.backend.uploadedFiles['baru-1'], ['a.png']);

      await ensureVisibleAndTap(
        tester,
        find.widgetWithText(FilledButton, AppStrings.retryUpload),
      );
      await tester.pumpAndSettle();

      expect(s.creates, hasLength(1)); // aduan tidak dicipta semula
      expect(s.uploads.map((u) => u.url.path).toSet(), {
        '/api/v1/complaints/baru-1/images',
      });
      expect(s.backend.uploadedFiles['baru-1'], ['a.png', 'b.png', 'c.png']);
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    });

    testWidgets('muat naik gagal: Lihat Aduan tanpa cuba semula', (
      tester,
    ) async {
      final s = await _open(tester);
      s.backend.failUploadAttempts.add(1);
      await _fill(tester);
      s.picker.gallery = [photo('a.png')];
      await _addFromGallery(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.uploadsPending(1, 1)), findsOneWidget);

      await ensureVisibleAndTap(tester, find.text(AppStrings.viewComplaint));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
      expect(s.uploads, hasLength(1));
    });
  });

  group('Lokasi daripada geo tag', () {
    const kl = GeoTag(
      latitude: 3.1390030,
      longitude: 101.6868550,
      address: 'Jalan Sultan Ismail, Bukit Bintang, Kuala Lumpur',
    );
    const klNoAddress = GeoTag(latitude: 3.139003, longitude: 101.686855);

    String locationText(WidgetTester tester) => tester
        .widget<TextFormField>(fieldByLabel(AppStrings.locationLabel))
        .controller!
        .text;

    testWidgets('alamat diisi automatik dan dihantar sebagai location', (
      tester,
    ) async {
      final s = await _open(tester);
      await _fill(tester);
      s.camera.result = GeoCaptureSuccess(photo('geo_1.jpg'), geoTag: kl);
      await _takeGeoPhoto(tester);

      expect(locationText(tester), kl.address);
      expect(find.text(AppStrings.locationFilledAddress), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      await _waitSnackBarGone(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();
      expect(
        (jsonDecode(s.creates.single.body) as Map)['location'],
        kl.address,
      );
      expect(s.backend.uploadedFiles['baru-1'], ['geo_1.jpg']);
    });

    testWidgets('tiada alamat: latitud dan longitud', (tester) async {
      final s = await _open(tester);
      s.camera.result = GeoCaptureSuccess(
        photo('geo_1.jpg'),
        geoTag: klNoAddress,
      );
      await _takeGeoPhoto(tester);

      expect(locationText(tester), '3.139003, 101.686855');
      expect(find.text(AppStrings.locationFilledCoordinates), findsOneWidget);
    });

    testWidgets('lokasi gagal diperoleh: gambar tetap dilampirkan, Lokasi '
        'diisi manual', (tester) async {
      final s = await _open(tester);
      await _fill(tester);
      s.camera.result = GeoCaptureSuccess(photo('geo_1.jpg')); // tiada geoTag
      await _takeGeoPhoto(tester);

      expect(find.byType(Image), findsOneWidget);
      expect(locationText(tester), isEmpty);
      expect(find.text(AppStrings.geoLocationUnavailable), findsOneWidget);

      await tester.enterText(
        fieldByLabel(AppStrings.locationLabel),
        'Depan Surau Al-Hidayah',
      );
      await _waitSnackBarGone(tester);
      await ensureVisibleAndTap(tester, _submit);
      await tester.pumpAndSettle();
      expect(
        (jsonDecode(s.creates.single.body) as Map)['location'],
        'Depan Surau Al-Hidayah',
      );
      expect(s.backend.uploadedFiles['baru-1'], ['geo_1.jpg']);
    });

    testWidgets('lokasi yang ditaip pengguna tidak ditulis ganti; boleh '
        'pilih "Guna lokasi gambar"', (tester) async {
      final s = await _open(tester);
      await tester.enterText(
        fieldByLabel(AppStrings.locationLabel),
        'Depan Surau Al-Hidayah',
      );
      s.camera.result = GeoCaptureSuccess(photo('geo_1.jpg'), geoTag: kl);
      await _takeGeoPhoto(tester);

      expect(locationText(tester), 'Depan Surau Al-Hidayah');
      expect(find.text(AppStrings.locationKeptManual), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      await tester.tap(find.text(AppStrings.useGeoLocation));
      await tester.pumpAndSettle();
      expect(locationText(tester), kl.address);
    });

    testWidgets('gambar kedua mengemas kini lokasi yang diisi automatik', (
      tester,
    ) async {
      final s = await _open(tester);
      s.camera.result = GeoCaptureSuccess(
        photo('geo_1.jpg'),
        geoTag: klNoAddress,
      );
      await _takeGeoPhoto(tester);
      expect(locationText(tester), klNoAddress.coordinates);

      s.camera.result = GeoCaptureSuccess(photo('geo_2.jpg'), geoTag: kl);
      await _takeGeoPhoto(tester);
      expect(locationText(tester), kl.address);
      expect(find.byType(Image), findsNWidgets(2));
    });

    test('GeoTag: format alamat, koordinat dan had 255 aksara', () {
      expect(
        GeoTag.formatAddress([
          ' Jalan Mawar ',
          null,
          '',
          'Kuala Lumpur',
          'kuala lumpur',
        ]),
        'Jalan Mawar, Kuala Lumpur',
      );
      expect(GeoTag.formatAddress([null, ' ']), isNull);
      expect(
        const GeoTag(latitude: -6.2, longitude: 106.816666).coordinates,
        '-6.200000, 106.816666',
      );
      final long = GeoTag(latitude: 1, longitude: 2, address: 'a' * 300);
      expect(long.locationText.length, GeoTag.maxLength);
      expect(
        const GeoTag(latitude: 1, longitude: 2, address: '  ').locationText,
        '1.000000, 2.000000',
      );
    });
  });

  group('NewComplaintController', () {
    test(
      'henti pada kegagalan pertama; cuba semula hanya yang belum',
      () async {
        final backend = FakeBackend.sample()..failUploadAttempts.add(1);
        final repo = ComplaintsRepository(
          ApiClient(
            tokenProvider: () async => Fixtures.token,
            httpClient: MockClient(backend.handle),
          ),
        );
        var revisions = 0;
        repo.revision.addListener(() => revisions++);
        final c = NewComplaintController(repo)
          ..addPhotos([photo('a.png'), photo('b.png')]);

        final done = await c.submit(
          categoryUuid: _lampuJalan,
          title: 'Tajuk',
          description: 'Keterangan',
        );
        expect(done, isFalse);
        expect(c.created?.uuid, 'baru-1');
        expect(c.images.map((i) => i.status), [
          UploadStatus.failed,
          UploadStatus.pending,
        ]);
        expect(c.canEditImages, isFalse);
        expect(revisions, greaterThan(0));

        expect(await c.retryUploads(), isTrue);
        expect(backend.uploadedFiles['baru-1'], ['a.png', 'b.png']);
        expect(backend.uploadAttempts, 3);
      },
    );
  });
}
