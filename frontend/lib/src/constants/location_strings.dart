import 'package:traveltrack/src/models/app_language.dart';

/// Textes affichés autour de la géolocalisation de l'utilisateur sur la carte.
abstract final class LocationStrings {
  static String get permissionRequiredMessage => localized(
    french:
        'La localisation est nécessaire pour afficher les quêtes autour de vous.',
    english: 'Location access is needed to show the quests around you.',
  );
  static String get permissionBlockedHint => localized(
    french:
        "Votre navigateur bloque l'accès à votre position. Autorisez-le via "
        "l'icône à gauche de l'adresse du site, puis réessayez.",
    english:
        'Your browser is blocking access to your location. Allow it using the '
        'icon to the left of the site address, then try again.',
  );
  static String get locationNotSupportedMessage => localized(
    french: 'Votre navigateur ne permet pas de vous géolocaliser.',
    english: 'Your browser does not support geolocation.',
  );
  static String get positionUnavailableMessage => localized(
    french:
        'Position introuvable pour le moment. Vérifiez votre connexion puis '
        'réessayez.',
    english:
        'Your location can\'t be found right now. Check your connection and '
        'try again.',
  );
  static String get enableLocationAction =>
      localized(french: 'Activer la localisation', english: 'Enable location');
  static String get retryAction =>
      localized(french: 'Réessayer', english: 'Try again');
  static String get closeMessageTooltip =>
      localized(french: 'Fermer', english: 'Close');
  static String get recenterButtonLabel => localized(
    french: 'Recentrer sur ma position',
    english: 'Center on my location',
  );
}
