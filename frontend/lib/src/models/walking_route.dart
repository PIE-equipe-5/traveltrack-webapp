import 'package:latlong2/latlong.dart';

/// Itinéraire piéton calculé par le backend (`GET /api/directions`).
class WalkingRoute {
  const WalkingRoute({
    required this.points,
    required this.distanceInMeters,
    required this.durationInSeconds,
  });

  /// Tracé à suivre, du départ à la destination.
  final List<LatLng> points;
  final double distanceInMeters;
  final double durationInSeconds;

  factory WalkingRoute.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>;
    return WalkingRoute(
      points: rawPoints.map((rawPoint) {
        final pointJson = rawPoint as Map<String, dynamic>;
        return LatLng(
          (pointJson['latitude'] as num).toDouble(),
          (pointJson['longitude'] as num).toDouble(),
        );
      }).toList(),
      distanceInMeters: (json['distanceInMeters'] as num).toDouble(),
      durationInSeconds: (json['durationInSeconds'] as num).toDouble(),
    );
  }
}
