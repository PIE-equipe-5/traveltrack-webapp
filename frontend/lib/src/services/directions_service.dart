import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/models/walking_route.dart';
import 'package:traveltrack/src/services/supabase_client.dart';

/// Aucun chemin piéton n'existe entre les deux points.
class RouteNotFoundException implements Exception {
  const RouteNotFoundException();
}

/// Le calcul a échoué (réseau, délai dépassé, service indisponible...).
class DirectionsUnavailableException implements Exception {
  const DirectionsUnavailableException(this.cause);

  final Object cause;
}

/// Demande au backend l'itinéraire piéton entre l'utilisateur et une quête.
/// Le backend relaie la demande à OpenRouteService.
class DirectionsService {
  static const _requestTimeout = Duration(seconds: 10);

  static String get _baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';

  Future<WalkingRoute> fetchWalkingRoute({
    required UserLocation from,
    required LatLng to,
  }) async {
    final directionsUri = Uri.parse('$_baseUrl/api/directions').replace(
      queryParameters: {
        'fromLat': from.latitude.toString(),
        'fromLng': from.longitude.toString(),
        'toLat': to.latitude.toString(),
        'toLng': to.longitude.toString(),
      },
    );

    final http.Response response;
    try {
      final accessToken = supabase.auth.currentSession?.accessToken;
      response = await http
          .get(
            directionsUri,
            headers: {
              if (accessToken != null) 'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(_requestTimeout);
    } catch (requestError) {
      throw DirectionsUnavailableException(requestError);
    }

    if (response.statusCode == 404) throw const RouteNotFoundException();
    if (response.statusCode != 200) {
      throw DirectionsUnavailableException(
        'HTTP ${response.statusCode}: ${response.body}',
      );
    }

    try {
      return WalkingRoute.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    } catch (parsingError) {
      throw DirectionsUnavailableException(parsingError);
    }
  }
}
