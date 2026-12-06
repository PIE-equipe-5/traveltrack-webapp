import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/models/walking_route.dart';
import 'package:traveltrack/src/services/directions_service.dart';
import 'package:traveltrack/src/services/location_service.dart';
import 'package:traveltrack/src/services/permission_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/map_route_viewmodel.dart';

/// Services jamais appelés : le faux ViewModel de localisation ci-dessous
/// remplace toute la logique qui les utiliserait.
class UnusedLocationService implements LocationService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnusedPermissionService implements PermissionService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Position pilotée par le test, sans géolocalisation réelle.
class FakeMapLocationViewModel extends MapLocationViewModel {
  FakeMapLocationViewModel()
    : super(
        locationService: UnusedLocationService(),
        permissionService: UnusedPermissionService(),
      );

  UserLocation? simulatedLocation;
  bool isLocationErrorSimulated = false;
  int recenterRequestCount = 0;
  int pauseFollowingCount = 0;

  @override
  UserLocation? get currentLocation => simulatedLocation;

  @override
  bool get hasLocationError => isLocationErrorSimulated;

  @override
  Future<void> onRecenterButtonPressed() async => recenterRequestCount++;

  @override
  void pauseFollowingUser() => pauseFollowingCount++;

  void simulateLocation(UserLocation location) {
    simulatedLocation = location;
    notifyListeners();
  }

  void simulateLocationError() {
    isLocationErrorSimulated = true;
    notifyListeners();
  }
}

/// Chaque demande d'itinéraire attend que le test la termine.
class FakeDirectionsService implements DirectionsService {
  final List<Completer<WalkingRoute>> pendingRouteRequests = [];
  final List<UserLocation> requestOrigins = [];

  @override
  Future<WalkingRoute> fetchWalkingRoute({
    required UserLocation from,
    required LatLng to,
  }) {
    requestOrigins.add(from);
    final routeRequest = Completer<WalkingRoute>();
    pendingRouteRequests.add(routeRequest);
    return routeRequest.future;
  }
}

const eiffelTowerLocation = UserLocation(
  latitude: 48.8584,
  longitude: 2.2945,
  accuracyInMeters: 10,
);
// Environ 110 m au nord de la tour Eiffel.
const locationSlightlyNorth = UserLocation(
  latitude: 48.8594,
  longitude: 2.2945,
  accuracyInMeters: 10,
);

const louvreQuest = Quest(
  id: 'louvre',
  title: 'Le Louvre',
  category: QuestCategory.culture,
  description: '',
  xp: 50,
  imageUrl: '',
  lat: 48.8606,
  lng: 2.3376,
);

WalkingRoute buildWalkingRoute({double distanceInMeters = 3700}) {
  return WalkingRoute(
    points: const [LatLng(48.8584, 2.2945), LatLng(48.8606, 2.3376)],
    distanceInMeters: distanceInMeters,
    durationInSeconds: 2700,
  );
}

void main() {
  late FakeMapLocationViewModel fakeLocationViewModel;
  late FakeDirectionsService fakeDirectionsService;
  late DateTime simulatedNow;
  late MapRouteViewModel routeViewModel;

  setUp(() {
    fakeLocationViewModel = FakeMapLocationViewModel();
    fakeDirectionsService = FakeDirectionsService();
    simulatedNow = DateTime(2026, 11, 27, 10);
    routeViewModel = MapRouteViewModel(
      locationViewModel: fakeLocationViewModel,
      directionsService: fakeDirectionsService,
      currentTimeProvider: () => simulatedNow,
    );
  });

  test('calcule et affiche l’itinéraire quand la position est connue', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    final cameraFitRequests = <List<LatLng>>[];
    routeViewModel.cameraFitRequests.listen(cameraFitRequests.add);

    unawaited(routeViewModel.showRouteToQuest(louvreQuest));
    expect(routeViewModel.status, MapRouteStatus.loading);

    fakeDirectionsService.pendingRouteRequests.single.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();

    expect(routeViewModel.status, MapRouteStatus.ready);
    expect(routeViewModel.route?.distanceInMeters, 3700);
    expect(cameraFitRequests, hasLength(1));
    expect(fakeLocationViewModel.pauseFollowingCount, 1);
  });

  test('attend la position avant de calculer l’itinéraire', () async {
    await routeViewModel.showRouteToQuest(louvreQuest);

    expect(routeViewModel.status, MapRouteStatus.waitingForLocation);
    expect(fakeLocationViewModel.recenterRequestCount, 1);
    expect(fakeDirectionsService.pendingRouteRequests, isEmpty);

    fakeLocationViewModel.simulateLocation(eiffelTowerLocation);
    expect(routeViewModel.status, MapRouteStatus.loading);
    expect(fakeDirectionsService.pendingRouteRequests, hasLength(1));
  });

  test('signale une position introuvable au lieu d’attendre sans fin', () async {
    await routeViewModel.showRouteToQuest(louvreQuest);

    fakeLocationViewModel.simulateLocationError();

    expect(routeViewModel.status, MapRouteStatus.locationUnavailable);
  });

  test('aucun chemin piéton donne routeNotFound', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));

    fakeDirectionsService.pendingRouteRequests.single.completeError(
      const RouteNotFoundException(),
    );
    await pumpEventQueue();

    expect(routeViewModel.status, MapRouteStatus.routeNotFound);
    expect(routeViewModel.route, isNull);
  });

  test('un échec du service donne unavailable, puis Réessayer relance', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));
    fakeDirectionsService.pendingRouteRequests.single.completeError(
      const DirectionsUnavailableException('timeout'),
    );
    await pumpEventQueue();
    expect(routeViewModel.status, MapRouteStatus.unavailable);

    unawaited(routeViewModel.retry());
    fakeDirectionsService.pendingRouteRequests.last.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();

    expect(fakeDirectionsService.pendingRouteRequests, hasLength(2));
    expect(routeViewModel.status, MapRouteStatus.ready);
  });

  test('recalcule seulement après 50 m et 15 s de marche', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));
    fakeDirectionsService.pendingRouteRequests.single.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();

    // Assez loin, mais trop tôt : pas de recalcul.
    simulatedNow = simulatedNow.add(const Duration(seconds: 5));
    fakeLocationViewModel.simulateLocation(locationSlightlyNorth);
    expect(fakeDirectionsService.pendingRouteRequests, hasLength(1));

    // Assez tard et assez loin : recalcul en arrière-plan.
    simulatedNow = simulatedNow.add(const Duration(seconds: 20));
    fakeLocationViewModel.simulateLocation(locationSlightlyNorth);
    expect(fakeDirectionsService.pendingRouteRequests, hasLength(2));
    expect(routeViewModel.status, MapRouteStatus.ready);
  });

  test('un recalcul en échec garde l’itinéraire affiché', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));
    fakeDirectionsService.pendingRouteRequests.single.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();

    simulatedNow = simulatedNow.add(const Duration(seconds: 20));
    fakeLocationViewModel.simulateLocation(locationSlightlyNorth);
    fakeDirectionsService.pendingRouteRequests.last.completeError(
      const DirectionsUnavailableException('timeout'),
    );
    await pumpEventQueue();

    expect(routeViewModel.status, MapRouteStatus.ready);
    expect(routeViewModel.route, isNotNull);
  });

  test('une réponse arrivée après la fermeture est ignorée', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));

    routeViewModel.clearRoute();
    fakeDirectionsService.pendingRouteRequests.single.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();

    expect(routeViewModel.status, MapRouteStatus.idle);
    expect(routeViewModel.route, isNull);
    expect(routeViewModel.isActive, isFalse);
  });

  test('détecte l’arrivée près de la quête', () async {
    fakeLocationViewModel.simulatedLocation = eiffelTowerLocation;
    unawaited(routeViewModel.showRouteToQuest(louvreQuest));
    fakeDirectionsService.pendingRouteRequests.single.complete(
      buildWalkingRoute(),
    );
    await pumpEventQueue();
    expect(routeViewModel.hasArrived, isFalse);

    fakeLocationViewModel.simulateLocation(
      const UserLocation(
        latitude: 48.8606,
        longitude: 2.3376,
        accuracyInMeters: 10,
      ),
    );

    expect(routeViewModel.hasArrived, isTrue);
  });
}
