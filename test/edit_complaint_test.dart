import 'dart:async';
import 'dart:convert';

import 'package:eaduan/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'helpers/test_harness.dart';

// FakeBackend.sample(): aduan-3 berstatus `new` (lokasi "Lorong 3, Taman
// Ujian"); aduan-1 berstatus `resolved`. Kedua-duanya dalam Aduan Terkini.

class _Setup {
  _Setup(this.harness, this.backend);
  final TestHarness harness;
  final FakeBackend backend;

  List<http.Request> get patches =>
      harness.requests.where((r) => r.method == 'PATCH').toList();

  int loadsWithPerPage(String perPage) => harness
      .requestsTo('/api/v1/complaints')
      .where((r) => r.url.queryParameters['per_page'] == perPage)
      .length;
}

Future<_Setup> _openDetail(
  WidgetTester tester,
  String title, {
  Future<http.Response> Function(http.Request, FakeBackend)? intercept,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final backend = FakeBackend.sample();
  final harness = TestHarness(
    initialToken: Fixtures.token,
    handler: (r) =>
        intercept != null ? intercept(r, backend) : backend.handle(r),
  );
  await harness.pumpApp(tester);
  await _tapRecent(tester, title);
  return _Setup(harness, backend);
}

/// Kad Aduan Terkini mungkin di bawah lipatan skrin -> tatal dahulu.
Future<void> _tapRecent(WidgetTester tester, String title) async {
  await tester.scrollUntilVisible(
    find.text(title),
    200,
    scrollable: find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first,
  );
  await ensureVisibleAndTap(tester, find.text(title));
  await tester.pumpAndSettle();
}

Future<void> _openEdit(WidgetTester tester) async {
  await tester.tap(find.text(AppStrings.editComplaint));
  await tester.pumpAndSettle();
}

Finder get _save => find.widgetWithText(FilledButton, AppStrings.saveChanges);

void main() {
  testWidgets('butang Kemaskini hanya untuk status Baharu', (tester) async {
    await _openDetail(tester, 'Sampah tidak dikutip 1'); // resolved
    expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    expect(find.text(AppStrings.editComplaint), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tapRecent(tester, 'Sampah tidak dikutip 3'); // new
    expect(find.text(AppStrings.editComplaint), findsOneWidget);
  });

  testWidgets('borang diisi tajuk & lokasi; simpan melalui PATCH; refresh '
      'Butiran, Papan Pemuka & Aduan Saya', (tester) async {
    final s = await _openDetail(tester, 'Sampah tidak dikutip 3');
    final recentBefore = s.loadsWithPerPage('3');
    await _openEdit(tester);

    final title = tester.widget<TextFormField>(
      fieldByLabel(AppStrings.titleLabel),
    );
    final location = tester.widget<TextFormField>(
      fieldByLabel(AppStrings.locationLabel),
    );
    expect(title.controller!.text, 'Sampah tidak dikutip 3');
    expect(location.controller!.text, 'Lorong 3, Taman Ujian');

    await tester.enterText(
      fieldByLabel(AppStrings.titleLabel),
      'Sampah tidak dikutip sejak Isnin',
    );
    await tester.enterText(fieldByLabel(AppStrings.locationLabel), '');
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();

    final patch = s.patches.single;
    expect(patch.url.path, '/api/v1/complaints/aduan-3');
    expect(jsonDecode(patch.body), {
      'title': 'Sampah tidak dikutip sejak Isnin',
      'location': null, // dikosongkan
    });

    // Kembali ke Butiran yang dimuat semula.
    expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    expect(find.text('Sampah tidak dikutip sejak Isnin'), findsOneWidget);
    expect(find.text(AppStrings.location), findsNothing);
    expect(find.text(AppStrings.complaintUpdated), findsOneWidget);
    expect(
      s.harness.requestsTo('/api/v1/complaints/aduan-3').length,
      greaterThanOrEqualTo(2),
    );

    // Papan Pemuka dimuat semula (Aduan Terkini).
    expect(s.loadsWithPerPage('3'), greaterThan(recentBefore));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Sampah tidak dikutip sejak Isnin'), findsOneWidget);
  });

  testWidgets('hanya medan yang berubah dihantar', (tester) async {
    final s = await _openDetail(tester, 'Sampah tidak dikutip 3');
    await _openEdit(tester);
    await tester.enterText(
      fieldByLabel(AppStrings.locationLabel),
      '  Jalan Mawar 3  ',
    );
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();

    expect(jsonDecode(s.patches.single.body), {'location': 'Jalan Mawar 3'});
    expect(find.text('Jalan Mawar 3'), findsOneWidget);
  });

  testWidgets('tiada perubahan: tiada PATCH', (tester) async {
    final s = await _openDetail(tester, 'Sampah tidak dikutip 3');
    await _openEdit(tester);
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.noChanges), findsOneWidget);
    expect(s.patches, isEmpty);
    expect(find.text(AppStrings.editComplaint), findsOneWidget); // kekal
  });

  testWidgets('validasi: tajuk kosong (tempatan) dan 422 pelayan per medan', (
    tester,
  ) async {
    final s = await _openDetail(
      tester,
      'Sampah tidak dikutip 3',
      intercept: (r, b) async => r.method == 'PATCH'
          ? jsonResponse({
              'message': 'Lokasi tidak boleh melebihi 255 aksara.',
              'errors': {
                'location': ['Lokasi tidak boleh melebihi 255 aksara.'],
              },
            }, 422)
          : b.handle(r),
    );
    await _openEdit(tester);

    await tester.enterText(fieldByLabel(AppStrings.titleLabel), '   ');
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.validationTitleRequired), findsOneWidget);
    expect(s.patches, isEmpty);

    await tester.enterText(fieldByLabel(AppStrings.titleLabel), 'Tajuk baharu');
    await tester.enterText(fieldByLabel(AppStrings.locationLabel), 'Lokasi');
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();
    expect(
      find.text('Lokasi tidak boleh melebihi 255 aksara.'),
      findsOneWidget,
    );
    expect(find.text(AppStrings.editComplaint), findsOneWidget); // kekal
  });

  testWidgets('403 status berubah: Butiran dimuat semula dan pengguna '
      'dimaklumkan', (tester) async {
    final s = await _openDetail(tester, 'Sampah tidak dikutip 3');
    await _openEdit(tester);

    // Pentadbir mengambil tindakan semasa borang dibuka.
    s.backend.setStatus('aduan-3', 'in_progress');
    await tester.enterText(fieldByLabel(AppStrings.titleLabel), 'Tajuk baharu');
    await ensureVisibleAndTap(tester, _save);
    await tester.pumpAndSettle();

    expect(s.patches, hasLength(1));
    expect(find.text(AppStrings.complaintDetail), findsOneWidget);
    expect(find.text(AppStrings.complaintLocked), findsOneWidget);
    expect(find.text('Dalam Tindakan'), findsOneWidget);
    expect(find.text(AppStrings.editComplaint), findsNothing);
    expect(
      find.text('Sampah tidak dikutip 3'),
      findsOneWidget,
    ); // tidak berubah
  });

  testWidgets('"Sedang Diproses": butang dinyahaktifkan semasa PATCH', (
    tester,
  ) async {
    final hold = Completer<void>();
    final s = await _openDetail(
      tester,
      'Sampah tidak dikutip 3',
      intercept: (r, b) async {
        if (r.method == 'PATCH') await hold.future;
        return b.handle(r);
      },
    );
    await _openEdit(tester);
    await tester.enterText(fieldByLabel(AppStrings.titleLabel), 'Tajuk baharu');
    await ensureVisibleAndTap(tester, _save);
    await tester.pump();

    expect(find.text(AppStrings.processing), findsOneWidget);
    await tester.tap(find.text(AppStrings.processing), warnIfMissed: false);
    await tester.pump();
    expect(s.patches, hasLength(1));

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.complaintUpdated), findsOneWidget);
  });
}
