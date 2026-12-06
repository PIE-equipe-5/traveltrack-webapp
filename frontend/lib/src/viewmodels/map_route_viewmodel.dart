import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/models/walking_route.dart';
import 'package:traveltrack/src/services/directions_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';

enum MapRouteStatus {
  /// Aucun itinéraire demandé.
  idle,

  /// Itinéraire demandé, mais la position de l'utilisateur n'est pas connue.
  waitingForLocation,

  /// Position introuvable : impossible de calculer l'itinéraire.
  locationUnavailable,

  /// Calcul de l'itinéraire en cours.
  loading,

  /// Itinéraire affiché (mis à jour en arrière-plan quand l'utilisateur avance).
  ready,

  /// Aucun chemin piéton n'existe jusqu'à la quête.
  routeNotFound,

  /// Le calcul a échoué (réseau, service indisponible...).
  unavailable,
}

/// Gère l'itinéraire piéton entre la position de l'utilisateur et une quête :
/// calcul, mise à jour pendant la marche et détection de l'arrivée.
class MapRouteViewModel extends ChangeNotifier {
  MapRouteViewModel({
    required this._locationViewModel,
    DirectionsService? directionsService,
    DateTime Function()? currentTimeProvider,
  }) : _directionsService = directionsService ?? DirectionsService(),
       _currentTimeProvider = currentTimeProvider ?? DateTime.now {
    _locationViewModel.addListener(_onUserLocationStateChanged);
  }

  /// Distance parcourue depuis le dernier calcul au-delà de laquelle
  /// l'itinéraire est recalculé.
  static const recomputeDistanceInMeters = 50.0;

  /// Délai minimal entre deux recalculs, pour ménager le quota du service.
  static const minimumDelayBetweenRecomputes = Duration(seconds: 15);

  /// Rayon autour de la quête dans lequel l'utilisateur est considéré arrivé.
  static const arrivalRadiusInMeters = 30.0;

  static const _distanceCalculator = Distance();

  final MapLocationViewModel _locationViewModel;
  final DirectionsService _directionsService;
  final DateTime Function() _currentTimeProvider;
  final StreamController<List<LatLng>> _cameraFitRequestsController =
      StreamController<List<LatLng>>.broadcast();

  bool _isDisposed = false;
  int _latestRouteRequestNumber = 0;
  bool _isCameraFitPending = false;
  UserLocation? _lastComputationOrigin;
  DateTime? _lastComputationTime;

  MapRouteStatus _status = MapRouteStatus.idle;
  MapRouteStatus get status => _status;

  Quest? _destinationQuest;
  Quest? get destinationQuest => _destinationQuest;

  WalkingRoute? _route;
  WalkingRoute? get route => _route;

  bool _hasArrived = false;
  bool get hasArrived => _hasArrived;

  /// Vrai tant qu'un itinéraire est demandé, quel que soit son état.
  bool get isActive => _destinationQuest != null;

  /// Points que la carte doit cadrer après le calcul d'un nouvel itinéraire.
  Stream<List<LatLng>> get cameraFitRequests =>
      _cameraFitRequestsController.stream;

  /// Bouton « itinéraire » d'une quête.
  Future<void> showRouteToQuest(Quest quest) async {
    _destinationQuest = quest;
    _route = null;
    _isCameraFitPending = true;
    await _computeRouteFromCurrentLocation();
  }

  Future<void> retry() async {
    if (!isActive) return;
    _isCameraFitPending = true;
    await _computeRouteFromCurrentLocation();
  }

  void clearRoute() {
    _latestRouteRequestNumber++;
    _destinationQuest = null;
    _route = null;
    _hasArrived = false;
    _isCameraFitPending = false;
    _lastComputationOrigin = null;
    _lastComputationTime = null;
    _setStatus(MapRouteStatus.idle);
  }

  Future<void> _computeRouteFromCurrentLocation() async {
    final userLocation = _locationViewModel.currentLocation;
    if (userLocation != null) {
      await _computeRoute(from: userLocation, isBackgroundRefresh: false);
      return;
    }

    _setStatus(MapRouteStatus.waitingForLocation);
    try {
      // Réutilise le parcours d'autorisation existant ; la première position
      // reçue déclenchera le calcul via _onUserLocationStateChanged.
      await _locationViewModel.onRecenterButtonPressed();
    } catch (_) {
      if (_status == MapRouteStatus.waitingForLocation) {
        _setStatus(MapRouteStatus.locationUnavailable);
      }
    }
  }

  void _onUserLocationStateChanged() {
    if (!isActive || _isDisposed) return;

    final userLocation = _locationViewModel.currentLocation;
    if (_status == MapRouteStatus.waitingForLocation) {
      if (userLocation != null) {
        unawaited(_computeRoute(from: userLocation, isBackgroundRefresh: false));
      } else if (_locationViewModel.hasLocationError) {
        _setStatus(MapRouteStatus.locationUnavailable);
      }
      return;
    }

    if (userLocation == null) return;
    _updateArrival(userLocation);
    if (_status == MapRouteStatus.ready && _shouldRecompute(userLocation)) {
      unawaited(_computeRoute(from: userLocation, isBackgroundRefresh: true));
    }
  }

  bool _shouldRecompute(UserLocation userLocation) {
    if (_hasArrived) return false;
    final lastOrigin = _lastComputationOrigin;
    final lastTime = _lastComputationTime;
    if (lastOrigin == null || lastTime == null) return true;

    final elapsedSinceLastComputation = _currentTimeProvider().difference(
      lastTime,
    );
    if (elapsedSinceLastComputation < minimumDelayBetweenRecomputes) {
      return false;
    }
    return _distanceInMeters(lastOrigin, userLocation) >
        recomputeDistanceInMeters;
  }

  /// Un recalcul en arrière-plan garde l'itinéraire actuel affiché et ne le
  /// remplace qu'en cas de succès.
  Future<void> _computeRoute({
    required UserLocation from,
    required bool isBackgroundRefresh,
  }) async {
    final destinationQuest = _destinationQuest;
    if (destinationQuest == null) return;

    final routeRequestNumber = ++_latestRouteRequestNumber;
    _lastComputationOrigin = from;
    _lastComputationTime = _currentTimeProvider();
    _updateArrival(from);
    if (!isBackgroundRefresh) _setStatus(MapRouteStatus.loading);

    try {
      final computedRoute = await _directionsService.fetchWalkingRoute(
        from: from,
        to: LatLng(destinationQuest.lat, destinationQuest.lng),
      );
      if (!_isLatestRequest(routeRequestNumber)) return;

      _route = computedRoute;
      if (_isCameraFitPending) {
        _isCameraFitPending = false;
        _locationViewModel.pauseFollowingUser();
        _cameraFitRequestsController.add([
          LatLng(from.latitude, from.longitude),
          ...computedRoute.points,
        ]);
      }
      _setStatus(MapRouteStatus.ready);
    } on RouteNotFoundException {
      if (!_isLatestRequest(routeRequestNumber) || isBackgroundRefresh) return;
      _route = null;
      _setStatus(MapRouteStatus.routeNotFound);
    } catch (_) {
      if (!_isLatestRequest(routeRequestNumber) || isBackgroundRefresh) return;
      _route = null;
      _setStatus(MapRouteStatus.unavailable);
    }
  }

  bool _isLatestRequest(int routeRequestNumber) =>
      !_isDisposed && routeRequestNumber == _latestRouteRequestNumber;

  void _updateArrival(UserLocation userLocation) {
    final destinationQuest = _destinationQuest;
    if (destinationQuest == null) return;
    final distanceToQuestInMeters = _distanceCalculator.as(
      LengthUnit.Meter,
      LatLng(userLocation.latitude, userLocation.longitude),
      LatLng(destinationQuest.lat, destinationQuest.lng),
    );
    final hasArrivedNow = distanceToQuestInMeters <= arrivalRadiusInMeters;
    if (hasArrivedNow == _hasArrived) return;
    _hasArrived = hasArrivedNow;
    _notifyListenersIfActive();
  }

  double _distanceInMeters(UserLocation fromLocation, UserLocation toLocation) {
    return _distanceCalculator.as(
      LengthUnit.Meter,
      LatLng(fromLocation.latitude, fromLocation.longitude),
      LatLng(toLocation.latitude, toLocation.longitude),
    );
  }

  void _setStatus(MapRouteStatus newStatus) {
    _status = newStatus;
    _notifyListenersIfActive();
  }

  void _notifyListenersIfActive() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _locationViewModel.removeListener(_onUserLocationStateChanged);
    unawaited(_cameraFitRequestsController.close());
    super.dispose();
  }
}
