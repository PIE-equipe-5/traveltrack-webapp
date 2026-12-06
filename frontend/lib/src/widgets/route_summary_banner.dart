import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/directions_strings.dart';
import 'package:traveltrack/src/models/walking_route.dart';
import 'package:traveltrack/src/viewmodels/map_route_viewmodel.dart';

/// Bandeau en bas de la carte qui résume l'itinéraire vers une quête :
/// calcul en cours, durée et distance, arrivée, ou erreur avec « Réessayer ».
class RouteSummaryBanner extends StatelessWidget {
  const RouteSummaryBanner({
    super.key,
    required this.status,
    required this.destinationTitle,
    required this.route,
    required this.hasArrived,
    required this.onRetry,
    required this.onClose,
  });

  final MapRouteStatus status;
  final String destinationTitle;
  final WalkingRoute? route;
  final bool hasArrived;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  bool get _isLoading =>
      status == MapRouteStatus.loading ||
      status == MapRouteStatus.waitingForLocation;

  bool get _isError =>
      status == MapRouteStatus.routeNotFound ||
      status == MapRouteStatus.unavailable ||
      status == MapRouteStatus.locationUnavailable;

  String get _message {
    final currentRoute = route;
    return switch (status) {
      MapRouteStatus.waitingForLocation =>
        DirectionsStrings.waitingForLocationMessage,
      MapRouteStatus.loading => DirectionsStrings.computingRouteMessage,
      MapRouteStatus.locationUnavailable =>
        DirectionsStrings.locationRequiredMessage,
      MapRouteStatus.routeNotFound => DirectionsStrings.routeNotFoundMessage,
      MapRouteStatus.unavailable => DirectionsStrings.routeUnavailableMessage,
      MapRouteStatus.ready when hasArrived => DirectionsStrings.arrivedMessage,
      MapRouteStatus.ready when currentRoute != null =>
        DirectionsStrings.formatWalkingSummary(
          distanceInMeters: currentRoute.distanceInMeters,
          durationInSeconds: currentRoute.durationInSeconds,
        ),
      _ => DirectionsStrings.computingRouteMessage,
    };
  }

  Widget _buildLeadingIndicator(ColorScheme colorScheme) {
    if (_isLoading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    if (_isError) {
      return Icon(Icons.error_outline, color: colorScheme.error);
    }
    return Icon(
      hasArrived ? Icons.flag : Icons.directions_walk,
      color: colorScheme.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: colorScheme.surface,
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            _buildLeadingIndicator(colorScheme),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${DirectionsStrings.walkingRouteTitle} · $destinationTitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _message,
                      style: textTheme.titleMedium?.copyWith(
                        color: _isError
                            ? colorScheme.error
                            : colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_isError)
              TextButton(
                onPressed: onRetry,
                child: const Text(DirectionsStrings.retryAction),
              ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: DirectionsStrings.closeRouteTooltip,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}
