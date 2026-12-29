import 'package:traveltrack/src/constants/app_strings.dart';

/// Règles de validation partagées par les formulaires d'authentification.
/// Chaque fonction renvoie le message d'erreur, ou null si la saisie est valide.
class AuthFormValidators {
  const AuthFormValidators._();

  /// Longueur minimale imposée par défaut par Supabase Auth.
  static const int _minimumPasswordLength = 6;

  /// Avant le @ : les points séparent des caractères autorisés, donc jamais au
  /// début, à la fin ni à la suite (".@kirodes.fr" est refusé).
  static const String _emailLocalPartPattern =
      r"[a-zA-Z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[a-zA-Z0-9!#$%&'*+/=?^_`{|}~-]+)*";

  /// Après le @ : des segments sans tiret au début ni à la fin, puis une
  /// extension d'au moins deux lettres (ou internationalisée, en "xn--").
  static const String _emailDomainPattern =
      r'(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+'
      r'(?:[a-zA-Z]{2,63}|xn--[a-zA-Z0-9-]{1,59})';

  static final RegExp _emailPattern = RegExp(
    '^$_emailLocalPartPattern@$_emailDomainPattern\$',
  );

  static String? validateEmail(String? enteredEmail) {
    final trimmedEmail = enteredEmail?.trim() ?? '';
    if (trimmedEmail.isEmpty) return AppStrings.authEmailRequired;
    if (!_emailPattern.hasMatch(trimmedEmail)) {
      return AppStrings.authEmailInvalid;
    }
    return null;
  }

  static String? validateExistingPassword(String? enteredPassword) {
    if (enteredPassword == null || enteredPassword.isEmpty) {
      return AppStrings.authPasswordRequired;
    }
    return null;
  }

  static String? validateNewPassword(String? enteredPassword) {
    if (enteredPassword == null ||
        enteredPassword.length < _minimumPasswordLength) {
      return AppStrings.authPasswordTooShort(_minimumPasswordLength);
    }
    return null;
  }

  static String? validatePasswordConfirmation(
    String? enteredConfirmation,
    String expectedPassword,
  ) {
    if (enteredConfirmation != expectedPassword) {
      return AppStrings.authPasswordMismatch;
    }
    return null;
  }
}
