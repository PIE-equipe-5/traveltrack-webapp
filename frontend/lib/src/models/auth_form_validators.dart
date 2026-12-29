import 'package:traveltrack/src/constants/app_strings.dart';

/// Règles de validation partagées par les formulaires d'authentification.
/// Chaque fonction renvoie le message d'erreur, ou null si la saisie est valide.
class AuthFormValidators {
  const AuthFormValidators._();

  /// Longueur minimale imposée par défaut par Supabase Auth.
  static const int _minimumPasswordLength = 6;

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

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
