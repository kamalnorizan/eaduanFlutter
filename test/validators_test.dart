import 'package:eaduan/core/constants/app_strings.dart';
import 'package:eaduan/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('nama', () {
      expect(Validators.name(''), AppStrings.validationNameRequired);
      expect(Validators.name('   '), AppStrings.validationNameRequired);
      expect(Validators.name('a' * 256), AppStrings.validationNameTooLong);
      expect(Validators.name('Ahmad Faiz'), isNull);
    });

    test('e-mel', () {
      expect(Validators.email(null), AppStrings.validationEmailRequired);
      expect(Validators.email('ahmad'), AppStrings.validationEmailInvalid);
      expect(Validators.email('ahmad@x'), AppStrings.validationEmailInvalid);
      expect(Validators.email(' ahmad@example.com '), isNull);
    });

    test('kata laluan', () {
      expect(
        Validators.passwordRequired(''),
        AppStrings.validationPasswordRequired,
      );
      expect(Validators.passwordRequired('x'), isNull);
      expect(
        Validators.newPassword('1234567'),
        AppStrings.validationPasswordTooShort,
      );
      expect(Validators.newPassword('12345678'), isNull);
    });

    test('pengesahan kata laluan', () {
      expect(
        Validators.confirmPassword('', 'rahsia123'),
        AppStrings.validationConfirmRequired,
      );
      expect(
        Validators.confirmPassword('rahsia124', 'rahsia123'),
        AppStrings.validationConfirmMismatch,
      );
      expect(Validators.confirmPassword('rahsia123', 'rahsia123'), isNull);
    });
  });
}
