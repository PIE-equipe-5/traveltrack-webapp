import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:traveltrack/src/models/address_suggestion.dart';

/// La recherche d'adresse a échoué (réseau, service indisponible, réponse
/// illisible).
class GeocodingException implements Exception {
  const GeocodingException(this.cause);

  final Object cause;

  @override
  String toString() => 'GeocodingException: $cause';
}

/// Autocomplétion d'adresses et de lieux avec le service public de géocodage
/// de l'IGN (Géoplateforme, Base Adresse Nationale). Gratuit, sans clé d'API,
/// limité à la France.
///
/// Seul le texte tapé est envoyé : jamais la position de l'utilisateur.
class GeocodingService {
  GeocodingService({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  static const _host = 'data.geopf.fr';
  static const _searchPath = '/geocodage/search/';
  static const _requestTimeout = Duration(seconds: 8);
  static const maximumSuggestions = 5;

  /// Nombre de caractères à partir duquel une recherche est lancée.
  static const minimumQueryLength = 3;

  final http.Client _httpClient;

  /// Propose jusqu'à [maximumSuggestions] adresses ou lieux (monuments, parcs…)
  /// correspondant au début de [query].
  Future<List<AddressSuggestion>> searchAddresses(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.length < minimumQueryLength) return const [];

    final uri = Uri.https(_host, _searchPath, {
      'q': trimmedQuery,
      'autocomplete': '1',
      'index': 'address,poi',
      'limit': '$maximumSuggestions',
    });
    try {
      final response = await _httpClient.get(uri).timeout(_requestTimeout);
      if (response.statusCode != 200) {
        throw GeocodingException('HTTP ${response.statusCode}');
      }
      final decodedBody = jsonDecode(utf8.decode(response.bodyBytes));
      final features = decodedBody is Map<String, dynamic>
          ? decodedBody['features']
          : null;
      if (features is! List) {
        throw const GeocodingException('Réponse sans résultats lisibles');
      }
      return features
          .whereType<Map<String, dynamic>>()
          .map(AddressSuggestion.fromGeocodingFeature)
          .nonNulls
          .toList(growable: false);
    } on GeocodingException {
      rethrow;
    } catch (error) {
      throw GeocodingException(error);
    }
  }

  void dispose() => _httpClient.close();
}
