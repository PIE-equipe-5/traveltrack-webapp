import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/app_language.dart';
import 'package:traveltrack/src/models/auth_form_validators.dart';
import 'package:traveltrack/src/models/quest.dart';

void main() {
  tearDown(() => AppLanguage.current = AppLanguage.french);

  test('un navigateur en français affiche l’app en français', () {
    expect(
      AppLanguage.fromPreferredLanguageCodes(['fr', 'en']),
      AppLanguage.french,
    );
  });

  test('un navigateur dans une autre langue affiche l’app en anglais', () {
    expect(
      AppLanguage.fromPreferredLanguageCodes(['en', 'fr']),
      AppLanguage.english,
    );
    expect(AppLanguage.fromPreferredLanguageCodes(['de']), AppLanguage.english);
  });

  test('la première langue connue de l’app l’emporte', () {
    expect(
      AppLanguage.fromPreferredLanguageCodes(['br', 'fr', 'en']),
      AppLanguage.french,
    );
  });

  test('sans langue détectée, l’app reste en français', () {
    expect(
      AppLanguage.fromPreferredLanguageCodes(const []),
      AppLanguage.french,
    );
    expect(AppStrings.backButtonTooltip, 'Retour');
  });

  test('les textes suivent la langue courante', () {
    AppLanguage.current = AppLanguage.english;

    expect(AppStrings.backButtonTooltip, 'Back');
    expect(QuestCategory.histoire.label, 'History');
    expect(AuthFormValidators.validateEmail(''), 'Enter your email address.');
    expect(
      AppStrings.profileQuestFinishedOn(DateTime(2026, 12, 5)),
      'Completed on 5 Dec 2026',
    );
  });
}
