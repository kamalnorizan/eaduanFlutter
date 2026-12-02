import 'package:eaduan/core/constants/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_harness.dart';

/// Ujian UI borang (tiada permintaan rangkaian dibuat).
void main() {
  testWidgets('Log Masuk: validasi medan kosong dan e-mel tidak sah', (
    tester,
  ) async {
    final harness = TestHarness();
    await harness.pumpApp(tester);

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.tagline), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.login));
    await tester.pump();
    expect(find.text(AppStrings.validationEmailRequired), findsOneWidget);
    expect(find.text(AppStrings.validationPasswordRequired), findsOneWidget);

    await tester.enterText(fieldByLabel(AppStrings.email), 'ahmad');
    await tester.pump();
    expect(find.text(AppStrings.validationEmailInvalid), findsOneWidget);
    expect(harness.requests, isEmpty);
  });

  testWidgets('ikon papar/sembunyi kata laluan', (tester) async {
    await TestHarness().pumpApp(tester);

    EditableText editable() => tester.widget<EditableText>(
      find.descendant(
        of: fieldByLabel(AppStrings.password),
        matching: find.byType(EditableText),
      ),
    );

    expect(editable().obscureText, isTrue);
    await tester.tap(find.byTooltip(AppStrings.showPassword));
    await tester.pump();
    expect(editable().obscureText, isFalse);
    expect(find.byTooltip(AppStrings.hidePassword), findsOneWidget);
  });

  testWidgets('navigasi Log Masuk <-> Daftar Akaun', (tester) async {
    await TestHarness().pumpApp(tester);

    await scrollAndTap(tester, find.text(AppStrings.registerNow));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerSubtitle), findsOneWidget);

    await scrollAndTap(
      tester,
      find.widgetWithText(TextButton, AppStrings.login),
    );
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loginSubtitle), findsOneWidget);

    await scrollAndTap(tester, find.text(AppStrings.registerNow));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(AppStrings.back));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
  });

  testWidgets('Daftar Akaun: validasi tempatan semua medan', (tester) async {
    final harness = TestHarness();
    await harness.pumpApp(tester);
    await scrollAndTap(tester, find.text(AppStrings.registerNow));
    await tester.pumpAndSettle();

    final submit = find.widgetWithText(FilledButton, AppStrings.register);
    await ensureVisibleAndTap(tester, submit);
    expect(find.text(AppStrings.validationNameRequired), findsOneWidget);
    expect(find.text(AppStrings.validationEmailRequired), findsOneWidget);
    expect(find.text(AppStrings.validationPasswordRequired), findsOneWidget);
    expect(find.text(AppStrings.validationConfirmRequired), findsOneWidget);

    await tester.enterText(fieldByLabel(AppStrings.fullName), 'Ahmad Faiz');
    await tester.enterText(fieldByLabel(AppStrings.email), 'ahmad@example.com');
    await tester.enterText(fieldByLabel(AppStrings.password), 'rahsia12');
    await tester.enterText(
      fieldByLabel(AppStrings.confirmPassword),
      'rahsia13',
    );
    await ensureVisibleAndTap(tester, submit);
    expect(find.text(AppStrings.validationConfirmMismatch), findsOneWidget);
    expect(harness.requests, isEmpty);
  });

  testWidgets('skrin kecil dengan papan kekunci terbuka boleh ditatal', (
    tester,
  ) async {
    const screenHeight = 640.0;
    const keyboardHeight = 300.0;
    tester.view.physicalSize = const Size(360, screenHeight);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboardHeight);
    addTearDown(tester.view.reset);

    await TestHarness().pumpApp(tester);
    final login = find.widgetWithText(FilledButton, AppStrings.login);
    await tester.ensureVisible(login);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(login).dy,
      lessThanOrEqualTo(screenHeight - keyboardHeight),
    );

    await scrollAndTap(tester, find.text(AppStrings.registerNow));
    await tester.pumpAndSettle();
    final register = find.widgetWithText(FilledButton, AppStrings.register);
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(register).dy,
      lessThanOrEqualTo(screenHeight - keyboardHeight),
    );
  });
}
