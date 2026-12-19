import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/quest_progress_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/quest_journey_viewmodel.dart';
import 'package:traveltrack/src/views/quest_detail_screen.dart';
import 'package:traveltrack/src/widgets/quest_image.dart';

class _FakeLocationViewModel extends MapLocationViewModel {
  UserLocationStatus _fakeStatus = UserLocationStatus.notStarted;
  UserLocation? _fakeLocation;

  @override
  UserLocationStatus get status => _fakeStatus;

  @override
  UserLocation? get currentLocation => _fakeLocation;

  @override
  Future<void> startTrackingIfAlreadyAllowed() async {}

  void updateLocation(UserLocationStatus status, [UserLocation? location]) {
    _fakeStatus = status;
    _fakeLocation = location;
    notifyListeners();
  }
}

class _FakeProgressService extends QuestProgressService {
  bool fail = false;

  @override
  Future<QuestProgress> fetchProgress(String questId) async {
    if (fail) throw StateError('indisponible');
    return QuestProgress.fromJson({
      'id': questId,
      'title': 'Découvrir Paris',
      'category': 'histoire',
      'description': 'Une balade',
      'xp': 50,
      'image_url': null,
      'lat': 48.0,
      'lng': 2.0,
      'start_address': 'Paris',
      'validation_radius_meters': 100,
      'status': 'in_progress',
      'steps': [
        {
          'id': 'step-id',
          'step_number': 1,
          'title': 'La première étape',
          'description': 'Se rendre au lieu',
          'lat': 48.0,
          'lng': 2.0,
          'is_completed': true,
        },
      ],
    });
  }
}

void main() {
  testWidgets('affiche la mission et reprend la quête sur la carte', (
    tester,
  ) async {
    final service = _FakeProgressService();
    final location = _FakeLocationViewModel();
    final journey = QuestJourneyViewModel(
      service: service,
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );
    final router = GoRouter(
      initialLocation: '/quest',
      routes: [
        GoRoute(
          path: '/quest',
          builder: (_, _) => QuestDetailScreen(
            questId: 'quest-id',
            journey: journey,
            locationViewModel: location,
          ),
        ),
        GoRoute(
          path: '/map',
          builder: (_, _) => const Scaffold(body: Text('Carte')),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(journey.dispose);
    addTearDown(location.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final image = tester.getRect(find.byType(QuestImage));
    final backButton = tester.getRect(
      find.byTooltip(AppStrings.backButtonTooltip),
    );
    expect(image.top, 0);
    expect(image.width, 390);
    expect(image.contains(backButton.center), isTrue);
    expect(find.text(AppStrings.questDistance), findsOneWidget);
    expect(find.text(AppStrings.questSteps), findsOneWidget);
    expect(find.text(AppStrings.questGain), findsOneWidget);
    expect(find.text(AppStrings.questDistanceUnavailable), findsOneWidget);
    location.updateLocation(UserLocationStatus.locating);
    await tester.pump();
    expect(find.text(AppStrings.questDistanceLoading), findsOneWidget);
    location.updateLocation(
      UserLocationStatus.tracking,
      const UserLocation(latitude: 48.001, longitude: 2, accuracyInMeters: 10),
    );
    await tester.pump();
    expect(find.text('111 m'), findsOneWidget);
    location.updateLocation(
      UserLocationStatus.tracking,
      const UserLocation(latitude: 48.01, longitude: 2, accuracyInMeters: 10),
    );
    await tester.pump();
    expect(find.text('1.1 km'), findsOneWidget);
    location.updateLocation(UserLocationStatus.positionUnavailable);
    await tester.pump();
    expect(find.text(AppStrings.questDistanceUnavailable), findsOneWidget);
    expect(find.text('La première étape'), findsOneWidget);
    expect(find.text('Se rendre au lieu'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.tap(find.text('Reprendre la quête'));
    await tester.pumpAndSettle();

    expect(find.text('Carte'), findsOneWidget);
    expect(journey.activeProgress?.quest.id, 'quest-id');
  });

  testWidgets('affiche une erreur et permet de réessayer', (tester) async {
    final service = _FakeProgressService()..fail = true;
    final location = _FakeLocationViewModel();
    final journey = QuestJourneyViewModel(
      service: service,
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );
    addTearDown(journey.dispose);
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: QuestDetailScreen(
          questId: 'quest-id',
          journey: journey,
          locationViewModel: location,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Impossible de charger la progression.'), findsOneWidget);
    service.fail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Découvrir Paris'), findsOneWidget);
  });

  testWidgets('le bouton sur l’image revient à la carte', (tester) async {
    final location = _FakeLocationViewModel();
    final journey = QuestJourneyViewModel(
      service: _FakeProgressService(),
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );
    final router = GoRouter(
      initialLocation: '/quest',
      routes: [
        GoRoute(
          path: '/quest',
          builder: (_, _) => QuestDetailScreen(
            questId: 'quest-id',
            journey: journey,
            locationViewModel: location,
          ),
        ),
        GoRoute(
          path: '/map',
          builder: (_, _) => const Scaffold(body: Text('Carte')),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(journey.dispose);
    addTearDown(location.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(AppStrings.backButtonTooltip));
    await tester.pumpAndSettle();
    expect(find.text('Carte'), findsOneWidget);
  });
}
