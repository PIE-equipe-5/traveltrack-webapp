import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/auth_form_validators.dart';

void main() {
  group('validateEmail', () {
    const validEmails = [
      'marie@kirodes.fr',
      'marie.dupont@kirodes.fr',
      'marie+paris@mail.kirodes.co.uk',
      "o'connor_1@my-domain.com",
      'm@kirodes.fr',
      '  marie@kirodes.fr  ',
    ];
    for (final validEmail in validEmails) {
      test('accepte "$validEmail"', () {
        expect(AuthFormValidators.validateEmail(validEmail), isNull);
      });
    }

    const invalidEmails = [
      '.@kirodes.fr',
      '.marie@kirodes.fr',
      'marie.@kirodes.fr',
      'marie..dupont@kirodes.fr',
      '@kirodes.fr',
      'marie',
      'marie@kirodes',
      'marie@.fr',
      'marie@kirodes..fr',
      'marie@-kirodes.fr',
      'marie@kirodes-.fr',
      'marie@kirodes.f',
      'marie@@kirodes.fr',
      'marie dupont@kirodes.fr',
    ];
    for (final invalidEmail in invalidEmails) {
      test('refuse "$invalidEmail"', () {
        expect(
          AuthFormValidators.validateEmail(invalidEmail),
          AppStrings.authEmailInvalid,
        );
      });
    }

    test('demande une adresse quand le champ est vide', () {
      expect(
        AuthFormValidators.validateEmail('  '),
        AppStrings.authEmailRequired,
      );
      expect(
        AuthFormValidators.validateEmail(null),
        AppStrings.authEmailRequired,
      );
    });
  });
}
