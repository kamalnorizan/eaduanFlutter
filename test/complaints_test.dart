import 'dart:async';

import 'package:eaduan/core/constants/app_strings.dart';
import 'package:eaduan/core/network/api_client.dart';
import 'package:eaduan/core/network/api_exception.dart';
import 'package:eaduan/features/complaints/complaint_list_controller.dart';
import 'package:eaduan/features/complaints/data/complaint_models.dart';
import 'package:eaduan/features/complaints/data/complaints_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'helpers/test_harness.dart';

// Data FakeBackend.sample(): 23 aduan. status = [new, in_progress,
// resolved][i % 3] -> new 7, in_progress 8, resolved 8.

ComplaintsRepository _repo(List<http.Request> log, [Handler? handler]) =>
    ComplaintsRepository(
      ApiClient(
        tokenProvider: () async => Fixtures.token,
        httpClient: MockClient((r) {
          log.add(r);
          return (handler ?? backend)(r);
        }),
      ),
    );

Future<TestHarness> _signedIn(WidgetTester tester, {Handler? handler}) async {
  // Saiz telefon biasa (360 x 780 logik).
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final harness = TestHarness(
    initialToken: Fixtures.token,
    handler: handler ?? backend,
  );
  await harness.pumpApp(tester);
  return harness;
}

Future<void> _tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// Senarai menegak aduan (bukan medan carian / cip mendatar).
final Finder _listScrollable = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);

void main() {
  group('Model (struktur respons sebenar)', () {
    test('butiran: kategori, lokasi, gambar, respons', () {
      final d = ComplaintDetail.fromJson(Fixtures.detail);
      expect(d.status, ComplaintStatus.resolved);
      expect(d.status.label, 'Selesai');
      expect(d.category?.name, 'Sampah dan Kebersihan');
      expect(d.location, 'Lorong 10, Kawasan Perindustrian Ringan');
      expect(d.images.single.url, contains('signature='));
      expect(d.images.single.expiresAt, isNotNull);
      expect(d.responses, hasLength(3));
      expect(d.responses.first.responderName, 'Admin');
      expect(d.createdAt.toUtc(), DateTime.utc(2026, 11, 22, 9, 28, 53));
    });

    test('label status konsisten, bukan status_label API', () {
      final c = ComplaintSummary.fromJson({
        ...FakeBackend.shared.complaints[0],
        'status': 'in_progress',
        'status_label': 'Dalam Proses',
        'location': null,
      });
      expect(c.status.label, 'Dalam Tindakan');
      expect(c.location, isNull);
      expect(ComplaintStatus.newStatus.label, 'Baharu');
    });

    test('medan wajib tiada -> FormatException', () {
      expect(
        () => ComplaintSummary.fromJson({'title': 'x'}),
        throwsFormatException,
      );
    });
  });

  group('ComplaintsRepository', () {
    test('menghantar page, per_page, status, category, search', () async {
      final log = <http.Request>[];
      final page = await _repo(log).list(
        page: 2,
        perPage: 5,
        status: ComplaintStatus.inProgress,
        categoryUuid: 'cat-1',
        search: '  lampu ',
      );
      expect(log.single.url.queryParameters, {
        'page': '2',
        'per_page': '5',
        'status': 'in_progress',
        'category': 'cat-1',
        'search': 'lampu',
      });
      expect(page.meta.currentPage, 2);
    });

    test('per_page dihadkan kepada 50; carian kosong tidak dihantar', () async {
      final log = <http.Request>[];
      await _repo(log).list(perPage: 100, search: '   ');
      expect(log.single.url.queryParameters['per_page'], '50');
      expect(log.single.url.queryParameters.containsKey('search'), isFalse);
    });

    test('kiraan daripada meta.total setiap status', () async {
      final counts = await _repo([]).counts();
      expect(counts.total, 23);
      expect(counts.newCount, 7);
      expect(counts.inProgress, 8);
      expect(counts.resolved, 8);
    });

    test('404 -> mesej Bahasa Melayu', () async {
      await expectLater(
        _repo([]).detail('tiada'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.message,
            'message',
            AppStrings.complaintNotFound,
          ),
        ),
      );
    });

    test('kategori disimpan selepas berjaya', () async {
      final log = <http.Request>[];
      final repo = _repo(log);
      await repo.categories();
      await repo.categories();
      expect(log, hasLength(1));
      await repo.categories(refresh: true);
      expect(log, hasLength(2));
    });

    test('respons tanpa meta -> ServerException', () async {
      final repo = _repo([], (_) async => jsonResponse({'data': []}));
      await expectLater(repo.list(), throwsA(isA<ServerException>()));
    });
  });

  group('ComplaintListController', () {
    test('pagination: loadMore menambah sehingga halaman terakhir', () async {
      final c = ComplaintListController(_repo([]), perPage: 10);
      await c.refresh();
      expect(c.items, hasLength(10));
      expect(c.hasMore, isTrue);
      await c.loadMore();
      await c.loadMore();
      expect(c.items, hasLength(23));
      expect(c.hasMore, isFalse);
      await c.loadMore(); // tiada lagi
      expect(c.items, hasLength(23));
    });

    test('respons lapuk diabaikan apabila penapis bertukar', () async {
      final slow = Completer<http.Response>();
      final c = ComplaintListController(
        _repo([], (r) {
          if (r.url.queryParameters['status'] == 'new') return slow.future;
          return backend(r);
        }),
      );
      c.setStatus(ComplaintStatus.newStatus); // permintaan lambat
      c.setStatus(ComplaintStatus.resolved); // permintaan cepat
      await pumpEventQueue();
      expect(c.items, hasLength(8));

      // Respons "new" yang lambat tiba kemudian -> mesti diabaikan.
      slow.complete(
        await backend(
          http.Request(
            'GET',
            Uri.parse('https://x/api/v1/complaints?status=new'),
          ),
        ),
      );
      await pumpEventQueue();
      expect(c.status, ComplaintStatus.resolved);
      expect(c.loading, isFalse);
      expect(c.items, hasLength(8));
      expect(
        c.items.every((i) => i.status == ComplaintStatus.resolved),
        isTrue,
      );
    });

    test('ralat halaman pertama boleh dicuba semula', () async {
      var fail = true;
      final c = ComplaintListController(
        _repo([], (r) async {
          if (fail) throw http.ClientException('offline');
          return backend(r);
        }),
      );
      await c.refresh();
      expect(c.error, isA<NetworkException>());
      fail = false;
      await c.refresh();
      expect(c.error, isNull);
      expect(c.items, isNotEmpty);
    });
  });

  group('Papan Pemuka', () {
    testWidgets('nama daripada /me, ringkasan disahkan meta, aduan terkini', (
      tester,
    ) async {
      final harness = await _signedIn(tester);

      expect(find.text('Pengguna'), findsOneWidget);
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
      expect(find.text('23'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('8'), findsNWidgets(2));
      expect(find.text('Dalam Tindakan'), findsWidgets);

      // Aduan Terkini: per_page=3
      expect(
        harness.requests.any((r) => r.url.queryParameters['per_page'] == '3'),
        isTrue,
      );
      expect(find.text('Lampu jalan rosak 2'), findsOneWidget);
      expect(find.text(AppStrings.submitNewComplaint), findsOneWidget);
    });

    testWidgets('aduan terkini dibuka ke Butiran Aduan', (tester) async {
      final harness = await _signedIn(tester);
      await tester.tap(find.text('Sampah tidak dikutip 1'));
      await tester.pumpAndSettle();

      expect(harness.requestsTo('/api/v1/complaints/aduan-1'), hasLength(1));
      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
      expect(find.text('Sampah dan Kebersihan'), findsOneWidget);
      expect(
        find.text('Lorong 10, Kawasan Perindustrian Ringan'),
        findsOneWidget,
      );
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('${AppStrings.images} (1)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('${AppStrings.responses} (3)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('${AppStrings.responses} (3)'), findsOneWidget);
    });

    testWidgets('jubin status membuka Aduan dengan penapis', (tester) async {
      final harness = await _signedIn(tester);
      await tester.tap(find.text('7'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.myComplaints), findsOneWidget);
      expect(
        harness.requests.any(
          (r) =>
              r.url.queryParameters['status'] == 'new' &&
              r.url.queryParameters['per_page'] == '10',
        ),
        isTrue,
      );
      expect(find.text(AppStrings.resultCount(7)), findsOneWidget);
    });

    testWidgets('ringkasan gagal -> Cuba Semula', (tester) async {
      var fail = true;
      await _signedIn(
        tester,
        handler: (r) async {
          if (fail && r.url.queryParameters['per_page'] == '1') {
            return jsonResponse({'message': 'ralat'}, 500);
          }
          return backend(r);
        },
      );
      expect(
        find.textContaining(AppStrings.summaryUnavailable),
        findsOneWidget,
      );
      fail = false;
      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();
      expect(find.text('23'), findsOneWidget);
    });
  });

  group('Aduan Saya', () {
    testWidgets('senarai, pagination dan label status', (tester) async {
      final harness = await _signedIn(tester);
      await _tapNav(tester, AppStrings.navComplaints);

      expect(find.text(AppStrings.resultCount(23)), findsOneWidget);
      expect(find.text('Dalam Proses'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Sampah tidak dikutip 23'),
        400,
        scrollable: _listScrollable,
      );
      await tester.pumpAndSettle();
      final pages = harness
          .requestsTo('/api/v1/complaints')
          .map((r) => r.url.queryParameters)
          .where((q) => q['per_page'] == '10')
          .map((q) => q['page'])
          .toSet();
      expect(pages, containsAll(['1', '2', '3']));
    });

    testWidgets('penapis kategori daripada /categories', (tester) async {
      final harness = await _signedIn(tester);
      await _tapNav(tester, AppStrings.navComplaints);

      await tester.tap(find.text(AppStrings.filterCategory));
      await tester.pumpAndSettle();
      expect(harness.requestsTo('/api/v1/categories'), hasLength(1));
      await tester.tap(find.text('Lampu Jalan').last);
      await tester.pumpAndSettle();

      expect(
        harness.requests.last.url.queryParameters['category'],
        '01a23492-35ef-7516-a9c6-583c11f5e3dd',
      );
      expect(find.byType(InputChip), findsOneWidget);
    });

    testWidgets('penapis status dan data kosong', (tester) async {
      await _signedIn(tester);
      await _tapNav(tester, AppStrings.navComplaints);

      // Cip "Selesai" mungkin di luar skrin 360px -> tatal mendatar dahulu.
      await ensureVisibleAndTap(
        tester,
        find.widgetWithText(ChoiceChip, AppStrings.statusResolved),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.resultCount(8)), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'tiada-padanan');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.emptyFiltered), findsOneWidget);

      await tester.tap(find.text(AppStrings.clearFilters));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.resultCount(23)), findsOneWidget);
    });

    testWidgets('ralat rangkaian -> Cuba Semula', (tester) async {
      var fail = true;
      await _signedIn(
        tester,
        handler: (r) async {
          if (fail &&
              r.url.path == '/api/v1/complaints' &&
              r.url.queryParameters['per_page'] == '10') {
            throw http.ClientException('offline');
          }
          return backend(r);
        },
      );
      await _tapNav(tester, AppStrings.navComplaints);
      expect(find.text(AppStrings.errorNetwork), findsOneWidget);

      fail = false;
      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.resultCount(23)), findsOneWidget);
    });
  });

  group('Semak', () {
    testWidgets('medan carian terus fokus; carian tajuk', (tester) async {
      final harness = await _signedIn(tester);
      await _tapNav(tester, AppStrings.navSearch);

      expect(find.text(AppStrings.searchComplaints), findsOneWidget);
      final field = tester.widget<TextField>(
        find
            .descendant(
              of: find.byType(IndexedStack),
              matching: find.byType(TextField),
            )
            .last,
      );
      expect(field.focusNode?.hasFocus, isTrue);

      await tester.enterText(find.byWidget(field), 'lampu');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(harness.requests.last.url.queryParameters['search'], 'lampu');
      expect(find.text(AppStrings.resultCount(11)), findsOneWidget);
      expect(find.textContaining('Sampah tidak dikutip'), findsNothing);
    });
  });

  group('Butiran Aduan', () {
    testWidgets('404 -> mesej dan Cuba Semula', (tester) async {
      await _signedIn(
        tester,
        handler: (r) => r.url.path == '/api/v1/complaints/aduan-2'
            ? Future.value(jsonResponse({'message': 'No query results'}, 404))
            : backend(r),
      );
      await tester.tap(find.text('Lampu jalan rosak 2'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.complaintNotFound), findsOneWidget);
      expect(find.text(AppStrings.retry), findsOneWidget);
    });

    testWidgets('aduan tanpa lokasi tidak memaparkan baris Lokasi', (
      tester,
    ) async {
      await _signedIn(tester);
      await _tapNav(tester, AppStrings.navComplaints);
      await tester.scrollUntilVisible(
        find.text('Sampah tidak dikutip 5'),
        200,
        scrollable: _listScrollable,
      );
      await ensureVisibleAndTap(tester, find.text('Sampah tidak dikutip 5'));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.complaintDetail), findsOneWidget);
      expect(find.text(AppStrings.location), findsNothing);
      expect(find.text(AppStrings.noImages), findsOneWidget);
      expect(find.text(AppStrings.noResponses), findsOneWidget);
    });
  });

  group('Profil', () {
    testWidgets('maklumat akaun daripada /me', (tester) async {
      await _signedIn(tester);
      await _tapNav(tester, AppStrings.navProfile);

      expect(find.text('user@example.com'), findsWidgets);
      // Nama akaun ujian juga "Pengguna": header + baris Nama + Peranan.
      expect(find.text(AppStrings.roleUser), findsNWidgets(3));
      expect(find.text(AppStrings.role), findsOneWidget);
      expect(find.text(AppStrings.logout), findsOneWidget);
    });
  });
}
