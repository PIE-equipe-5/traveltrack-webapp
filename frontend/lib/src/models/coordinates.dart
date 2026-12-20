/// Bornes et lecture des coordonnées GPS saisies dans un formulaire.
abstract final class Coordinates {
  static const minimumLatitude = -90.0;
  static const maximumLatitude = 90.0;
  static const minimumLongitude = -180.0;
  static const maximumLongitude = 180.0;

  /// Nombre de décimales écrites dans les champs (≈ 10 cm de précision).
  static const writtenDecimals = 6;

  /// Lit un nombre saisi avec un point ou une virgule. `null` si illisible.
  static double? parse(String text) {
    final number = double.tryParse(text.trim().replaceAll(',', '.'));
    return number != null && number.isFinite ? number : null;
  }

  static bool isValidLatitude(double latitude) =>
      latitude >= minimumLatitude && latitude <= maximumLatitude;

  static bool isValidLongitude(double longitude) =>
      longitude >= minimumLongitude && longitude <= maximumLongitude;

  /// Texte à écrire dans un champ de coordonnée.
  static String format(double coordinate) =>
      coordinate.toStringAsFixed(writtenDecimals);
}
