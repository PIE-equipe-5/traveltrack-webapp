/// Textes affichés autour de l'itinéraire piéton vers une quête.
abstract final class DirectionsStrings {
  static const showRouteButtonLabel = "Afficher l'itinéraire à pied";
  static const walkingRouteTitle = 'Itinéraire à pied';
  static const computingRouteMessage = "Calcul de l'itinéraire…";
  static const waitingForLocationMessage = 'En attente de votre position…';
  static const routeNotFoundMessage =
      'Aucun itinéraire piéton trouvé jusqu’à cette quête.';
  static const routeUnavailableMessage =
      'Itinéraire indisponible pour le moment. Vérifiez votre connexion puis '
      'réessayez.';
  static const locationRequiredMessage =
      'Votre position est nécessaire pour calculer l’itinéraire.';
  static const arrivedMessage = 'Vous êtes arrivé !';
  static const retryAction = 'Réessayer';
  static const closeRouteTooltip = "Fermer l'itinéraire";
  static const routingAttribution = '© openrouteservice.org | HeiGIT';

  /// Résumé du trajet, par exemple « 12 min · 850 m » ou « 1 h 05 · 4,2 km ».
  static String formatWalkingSummary({
    required double distanceInMeters,
    required double durationInSeconds,
  }) {
    return '${_formatDuration(durationInSeconds)} · '
        '${_formatDistance(distanceInMeters)}';
  }

  static String _formatDuration(double durationInSeconds) {
    final roundedUpMinutes = (durationInSeconds / 60).ceil();
    final totalMinutes = roundedUpMinutes < 1 ? 1 : roundedUpMinutes;
    if (totalMinutes < 60) return '$totalMinutes min';
    final hours = totalMinutes ~/ 60;
    final remainingMinutes = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$hours h $remainingMinutes';
  }

  static String _formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) return '${distanceInMeters.round()} m';
    final kilometers = (distanceInMeters / 1000).toStringAsFixed(1);
    return '${kilometers.replaceAll('.', ',')} km';
  }
}
