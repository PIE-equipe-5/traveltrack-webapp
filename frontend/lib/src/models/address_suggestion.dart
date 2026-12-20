/// Adresse ou lieu proposé pendant la saisie d'une adresse, avec ses
/// coordonnées.
class AddressSuggestion {
  const AddressSuggestion({
    required this.label,
    required this.latitude,
    required this.longitude,
  });

  /// Texte affiché et enregistré comme adresse, ex. « 8 Rue de Rivoli 75004
  /// Paris » ou « Tour Eiffel, 75007 Paris ».
  final String label;
  final double latitude;
  final double longitude;

  /// Lit un résultat GeoJSON de l'API de géocodage de la Géoplateforme (IGN).
  /// Renvoie `null` si le résultat est incomplet.
  ///
  /// Les adresses ont un `label` prêt à afficher. Les points d'intérêt (POI)
  /// n'en ont pas : on le compose avec leur nom, code postal et ville, qui
  /// peuvent être des listes.
  static AddressSuggestion? fromGeocodingFeature(Map<String, dynamic> feature) {
    final geometry = feature['geometry'];
    final properties = feature['properties'];
    if (geometry is! Map<String, dynamic> ||
        properties is! Map<String, dynamic>) {
      return null;
    }
    final coordinates = geometry['coordinates'];
    if (coordinates is! List ||
        coordinates.length < 2 ||
        coordinates[0] is! num ||
        coordinates[1] is! num) {
      return null;
    }
    // GeoJSON : longitude d'abord, puis latitude.
    final longitude = (coordinates[0] as num).toDouble();
    final latitude = (coordinates[1] as num).toDouble();
    final label = _labelFromProperties(properties);
    if (label == null || !latitude.isFinite || !longitude.isFinite) {
      return null;
    }
    return AddressSuggestion(
      label: label,
      latitude: latitude,
      longitude: longitude,
    );
  }

  static String? _labelFromProperties(Map<String, dynamic> properties) {
    final addressLabel = _firstText(properties['label']);
    if (addressLabel != null) return addressLabel;

    final placeName =
        _firstText(properties['toponym']) ?? _firstText(properties['name']);
    if (placeName == null) return null;
    final postcode = _firstText(properties['postcode']);
    final city = _firstText(properties['city']);
    final locality = [?postcode, ?city].join(' ');
    return locality.isEmpty ? placeName : '$placeName, $locality';
  }

  /// Premier texte non vide d'une valeur qui peut être un texte ou une liste.
  static String? _firstText(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    if (value is List) {
      for (final item in value) {
        final text = _firstText(item);
        if (text != null) return text;
      }
    }
    return null;
  }
}
