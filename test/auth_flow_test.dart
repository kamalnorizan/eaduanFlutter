import 'dart:async';
import 'dart:convert';

import 'package:eaduan/core/constants/app_strings.dart';
import 'package:eaduan/features/auth/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'helpers/test_harness.dart';

Future<void> _fillLogin(WidgetTester tester) async {
  await tester.enterText(fieldByLabel(AppStrings.email), 'user@example.com');
  await tester.enterText(fieldByLabel(AppStrings.password), 'password');
}

Finder get _loginButton => find.widgetWithText(FilledButton, AppStrings.login);

/// Log Keluar kini berada dalam tab Profil.
Future<void> _logoutViaProfile(WidgetTester tester) async {
  await tester.tap(find.text(AppStrings.navProfile));
  await tester.pumpAndSettle();
  await ensureVisibleAndTap(tester, find.text(AppStrings.logout));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, AppStrings.logout));
  await tester.pumpAndSettle();
}

void main() {
  group('Log Masuk', () {
    testWidgets('berjaya: simpan token, sahkan /me dengan Bearer, buka '
        'Papan Pemuka', (tester) async {
      final harness = TestHarness(
        handler: (r) async => switch (r.url.path) {
          '/api/v1/login' => jsonResponse(Fixtures.login),
          '/api/v1/me' => jsonResponse(Fixtures.me),
          _ => backend(r),
        },
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pumpAndSettle();

      final login = harness.requestsTo('/api/v1/login').single;
      expect(login.method, 'POST');
      expect(login.headers['Authorization'], isNull);
      expect(login.headers['Accept'], 'application/json');
      expect(jsonDecode(login.body), {
        'email': 'user@example.com',
        'password': 'password',
      });

      final me = harness.requestsTo('/api/v1/me').single;
      expect(me.headers['Authorization'], 'Bearer ${Fixtures.token}');

      expect(harness.storage.token, Fixtures.token);
      expect(harness.session.status, SessionStatus.authenticated);
      expect(find.text('Pengguna'), findsOneWidget);
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
    });

    testWidgets('"Sedang Diproses" mencegah penghantaran berganda', (
      tester,
    ) async {
      final pending = Completer<http.Response>();
      final harness = TestHarness(
        handler: (r) => switch (r.url.path) {
          '/api/v1/login' => pending.future,
          '/api/v1/me' => Future.value(jsonResponse(Fixtures.me)),
          _ => backend(r),
        },
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pump();

      expect(find.text(AppStrings.processing), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      final emailField = tester.widget<TextField>(
        find.descendant(
          of: fieldByLabel(AppStrings.email),
          matching: find.byType(TextField),
        ),
      );
      expect(emailField.enabled, isFalse);

      await tester.tap(find.byType(FilledButton), warnIfMissed: false);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(harness.requestsTo('/api/v1/login'), hasLength(1));

      pending.complete(jsonResponse(Fixtures.login));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
    });

    testWidgets('422: ralat pelayan dipaparkan di bawah medan e-mel', (
      tester,
    ) async {
      final harness = TestHarness(
        handler: (_) async => jsonResponse(Fixtures.loginInvalid, 422),
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pumpAndSettle();

      expect(find.text('Emel atau kata laluan tidak sah.'), findsOneWidget);
      expect(find.text(AppStrings.processing), findsNothing);
      expect(harness.storage.token, isNull);

      // Ralat pelayan hilang sebaik medan diubah.
      await tester.enterText(
        fieldByLabel(AppStrings.email),
        'user2@example.com',
      );
      await tester.pump();
      expect(find.text('Emel atau kata laluan tidak sah.'), findsNothing);
    });

    testWidgets('429: mesej had permintaan dengan Retry-After', (tester) async {
      final harness = TestHarness(
        handler: (_) async => jsonResponse(
          {'message': 'Too Many Attempts.'},
          429,
          {'retry-after': '42'},
        ),
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pump();
      await tester.pump();

      expect(
        find.text(AppStrings.errorTooManyRequestsRetry(42)),
        findsOneWidget,
      );
    });

    testWidgets('rangkaian gagal: mesej tiada sambungan', (tester) async {
      final harness = TestHarness(
        handler: (_) => throw http.ClientException('Failed host lookup'),
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pump();
      await tester.pump();

      expect(find.text(AppStrings.errorNetwork), findsOneWidget);
      expect(find.text(AppStrings.login), findsWidgets);
    });

    testWidgets('500: mesej pelayan bermasalah', (tester) async {
      final harness = TestHarness(
        handler: (_) async => http.Response('<html>Server Error</html>', 500),
      );
      await harness.pumpApp(tester);
      await _fillLogin(tester);
      await tester.tap(_loginButton);
      await tester.pump();
      await tester.pump();

      expect(find.text(AppStrings.errorServer), findsOneWidget);
    });
  });

  group('Sesi', () {
    testWidgets('token tersimpan yang sah terus membuka Papan Pemuka', (
      tester,
    ) async {
      final harness = TestHarness(
        initialToken: Fixtures.token,
        handler: backend,
      );
      await harness.pumpApp(tester);

      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
      expect(
        harness.requestsTo('/api/v1/me').single.headers['Authorization'],
        'Bearer ${Fixtures.token}',
      );
    });

    testWidgets('401 semasa pemulihan: token dibuang, kembali ke Log Masuk', (
      tester,
    ) async {
      final harness = TestHarness(
        initialToken: 'token-lama',
        handler: (_) async => jsonResponse(Fixtures.unauthenticated, 401),
      );
      await harness.pumpApp(tester);

      expect(harness.storage.token, isNull);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.errorUnauthorized), findsOneWidget);
    });

    testWidgets('401 semasa sesi aktif (session timeout)', (tester) async {
      final harness = TestHarness(
        initialToken: Fixtures.token,
        handler: backend,
      );
      await harness.pumpApp(tester);
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);

      harness.handler = (_) async =>
          jsonResponse(Fixtures.unauthenticated, 401);
      await expectLater(harness.repository.me(), throwsA(anything));
      await tester.pumpAndSettle();

      expect(harness.storage.token, isNull);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.errorUnauthorized), findsOneWidget);
    });

    testWidgets('tiada rangkaian semasa pemulihan: papar "Cuba lagi"', (
      tester,
    ) async {
      final harness = TestHarness(
        initialToken: Fixtures.token,
        handler: (_) => throw http.ClientException('offline'),
      );
      await harness.pumpApp(tester);

      expect(find.text(AppStrings.sessionCheckFailed), findsOneWidget);
      expect(harness.storage.token, Fixtures.token);

      harness.handler = backend;
      await tester.tap(find.text(AppStrings.retry));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
    });

    testWidgets('logout: POST 204 tanpa membaca JSON, token dibuang', (
      tester,
    ) async {
      final harness = TestHarness(
        initialToken: Fixtures.token,
        handler: (r) async => switch (r.url.path) {
          '/api/v1/me' => jsonResponse(Fixtures.me),
          // Badan bukan JSON: membuktikan respons 204 tidak dinyahkod.
          '/api/v1/logout' => http.Response('bukan json', 204),
          _ => backend(r),
        },
      );
      await harness.pumpApp(tester);
      await _logoutViaProfile(tester);

      final logout = harness.requestsTo('/api/v1/logout').single;
      expect(logout.method, 'POST');
      expect(logout.headers['Authorization'], 'Bearer ${Fixtures.token}');
      expect(harness.storage.token, isNull);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.errorUnauthorized), findsNothing);
    });

    testWidgets('logout tanpa rangkaian tetap membuang token tempatan', (
      tester,
    ) async {
      final harness = TestHarness(
        initialToken: Fixtures.token,
        handler: (r) => r.url.path == '/api/v1/logout'
            ? throw http.ClientException('offline')
            : backend(r),
      );
      await harness.pumpApp(tester);
      await _logoutViaProfile(tester);

      expect(harness.storage.token, isNull);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
    });
  });

  group('Daftar Akaun', () {
    Future<void> openAndFill(WidgetTester tester) async {
      await scrollAndTap(tester, find.text(AppStrings.registerNow));
      await tester.pumpAndSettle();
      await tester.enterText(fieldByLabel(AppStrings.fullName), 'Ahmad Faiz');
      await tester.enterText(
        fieldByLabel(AppStrings.email),
        'ahmad@example.com',
      );
      await tester.enterText(fieldByLabel(AppStrings.password), 'rahsia12');
      await tester.enterText(
        fieldByLabel(AppStrings.confirmPassword),
        'rahsia12',
      );
    }

    final submit = find.widgetWithText(FilledButton, AppStrings.register);

    testWidgets('berjaya dengan token: hantar 4 medan, buka Papan Pemuka', (
      tester,
    ) async {
      final harness = TestHarness(
        handler: (r) async => switch (r.url.path) {
          '/api/v1/register' => jsonResponse(Fixtures.login, 201),
          '/api/v1/me' => jsonResponse(Fixtures.me),
          _ => backend(r),
        },
      );
      await harness.pumpApp(tester);
      await openAndFill(tester);
      await ensureVisibleAndTap(tester, submit);
      await tester.pumpAndSettle();

      expect(jsonDecode(harness.requestsTo('/api/v1/register').single.body), {
        'name': 'Ahmad Faiz',
        'email': 'ahmad@example.com',
        'password': 'rahsia12',
        'password_confirmation': 'rahsia12',
      });
      expect(harness.storage.token, Fixtures.token);
      expect(find.text(AppStrings.complaintSummary), findsOneWidget);
      expect(find.text(AppStrings.registerSubtitle), findsNothing);
    });

    testWidgets('berjaya tanpa token: kembali ke Log Masuk dengan mesej', (
      tester,
    ) async {
      final harness = TestHarness(
        handler: (_) async => jsonResponse({'data': Fixtures.user}, 201),
      );
      await harness.pumpApp(tester);
      await openAndFill(tester);
      await ensureVisibleAndTap(tester, submit);
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.registerSuccessPleaseLogin), findsOneWidget);
      expect(harness.storage.token, isNull);
    });

    testWidgets('422: ralat pelayan dipetakan ke setiap medan', (tester) async {
      final harness = TestHarness(
        handler: (_) async => jsonResponse(Fixtures.registerInvalid, 422),
      );
      await harness.pumpApp(tester);
      await openAndFill(tester);
      await ensureVisibleAndTap(tester, submit);
      await tester.pumpAndSettle();

      expect(find.text('Sila masukkan nama.'), findsOneWidget);
      expect(find.text('Alamat emel ini telah digunakan.'), findsOneWidget);
      expect(
        find.text(
          'Pengesahan kata laluan tidak sepadan.\n'
          'Kata laluan mestilah sekurang-kurangnya 8 aksara.',
        ),
        findsOneWidget,
      );
    });
  });
}
