import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/supabase_client.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/quest_journey_viewmodel.dart';
import 'package:traveltrack/src/views/map_screen.dart';
import 'package:traveltrack/src/widgets/nearby_quest_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final quest = <String, dynamic>{
    'id': 'quest-1',
    'title': 'Quête',
    'category': 'nature',
    'description': 'Description',
    'xp': 10,
    'image_url': null,
    'lat': 48.8566,
    'lng': 2.3522,
    'start_address': 'Paris',
    'validation_radius_meters': 100,
  };
  final otherQuest = <String, dynamic>{
    ...quest,
    'id': 'quest-2',
    'title': 'Autre quête',
    'lat': 48.857,
    'lng': 2.353,
  };
  final steps = [
    {
      'id': 'step-1',
      'step_number': 1,
      'title': 'Première étape',
      'description': 'Départ',
      'lat': 48.858,
      'lng': 2.354,
      'is_completed': true,
    },
    {
      'id': 'step-2',
      'step_number': 2,
      'title': 'Deuxième étape',
      'description': 'Arrivée',
      'lat': 48.859,
      'lng': 2.355,
      'is_completed': false,
    },
    {
      'id': 'step-3',
      'step_number': 3,
      'title': 'Troisième étape',
      'description': 'Dernier lieu',
      'lat': 48.860,
      'lng': 2.356,
      'is_completed': false,
    },
  ];

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.test',
      publishableKey: 'test-key',
      httpClient: MockClient(
        (request) async => http.Response(
          jsonEncode([quest, otherQuest]),
          200,
          headers: {'content-type': 'application/json'},
          request: request,
        ),
      ),
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: false),
    );
    await supabase.auth.setInitialSession(
      jsonEncode({
        'access_token': 'test-token',
        'token_type': 'bearer',
        'user': {'id': 'test-user'},
      }),
    );
  });

  tearDown(() => questJourneyViewModel.stop());

  testWidgets('affiche les étapes ou la quête selon le parcours actif', (
    tester,
  ) async {
    questJourneyViewModel.start(
      QuestProgress.fromJson({
        ...quest,
        'status': 'in_progress',
        'steps': steps,
      }),
    );
    await tester.pumpWidget(const MaterialApp(home: MapScreen()));
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    Set<LatLng> markerPoints() => tester
        .widget<MarkerLayer>(find.byType(MarkerLayer))
        .markers
        .map((marker) => marker.point)
        .toSet();

    const questPoint = LatLng(48.8566, 2.3522);
    const otherQuestPoint = LatLng(48.857, 2.353);
    const firstStepPoint = LatLng(48.858, 2.354);
    const secondStepPoint = LatLng(48.859, 2.355);
    const thirdStepPoint = LatLng(48.860, 2.356);
    final mapController = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    expect(mapController.camera.center, firstStepPoint);
    expect(mapController.camera.zoom, 16);
    expect(
      markerPoints(),
      containsAll([firstStepPoint, secondStepPoint, thirdStepPoint]),
    );
    expect(markerPoints(), isNot(contains(questPoint)));
    expect(markerPoints(), isNot(contains(otherQuestPoint)));
    expect(find.text('Première étape'), findsOneWidget);
    expect(find.text('Départ'), findsOneWidget);
    expect(find.text('Deuxième étape'), findsOneWidget);
    expect(find.text('Arrivée'), findsOneWidget);
    expect(find.text('Troisième étape'), findsOneWidget);
    expect(find.text('Dernier lieu'), findsOneWidget);
    final collapseButton = find.byType(QuestPanelDragHandle);
    final questTitle = find.text('Quête');
    final sheet = find.byKey(
      ValueKey('active-quest-sheet-${questJourneyViewModel.startRevision}'),
    );
    expect(
      find.descendant(of: sheet, matching: find.byIcon(Icons.close)),
      findsNothing,
    );
    expect(tester.getCenter(collapseButton).dx, tester.getCenter(sheet).dx);
    expect(
      tester.getBottomLeft(collapseButton).dy,
      lessThan(tester.getTopLeft(questTitle).dy),
    );
    await tester.ensureVisible(find.text('Dernier lieu'));
    await tester.pump();
    final stepsViewport = find.ancestor(
      of: find.text('Dernier lieu'),
      matching: find.byType(SingleChildScrollView),
    );
    expect(
      tester.getRect(find.text('Dernier lieu')).bottom,
      lessThanOrEqualTo(tester.getRect(stepsViewport).bottom),
    );

    await tester.drag(collapseButton, const Offset(0, 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text(AppStrings.questPanelExpand), findsOneWidget);
    expect(find.text('Première étape'), findsNothing);
    expect(questJourneyViewModel.activeProgress?.quest.id, 'quest-1');
    expect(markerPoints(), containsAll([firstStepPoint, secondStepPoint]));
    await questJourneyViewModel.verify(null);
    await tester.pump();
    expect(find.text(AppStrings.questPanelExpand), findsOneWidget);

    await tester.tap(find.text(AppStrings.questPanelExpand));
    await tester.pump();
    expect(find.text('Première étape'), findsOneWidget);
    await tester.tap(collapseButton);
    await tester.pump();
    await tester.drag(
      find.text(AppStrings.questPanelExpand),
      const Offset(0, -80),
    );
    await tester.pump();
    expect(find.text('Première étape'), findsOneWidget);
    await tester.tap(collapseButton);
    await tester.pump();

    const movedPoint = LatLng(48.861, 2.357);
    mapController.move(movedPoint, 15);
    await questJourneyViewModel.verify(null);
    await tester.pump();
    expect(mapController.camera.center, movedPoint);

    questJourneyViewModel.start(
      QuestProgress.fromJson({...quest, 'status': 'available', 'steps': []}),
    );
    await tester.pump();
    expect(find.text(AppStrings.questPanelExpand), findsNothing);
    expect(find.text(AppStrings.questNoSteps), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Paris'), findsOneWidget);
    expect(find.text('Nature'), findsOneWidget);
    expect(find.text(AppStrings.questExperience(10)), findsOneWidget);
    expect(mapController.camera.center, questPoint);
    expect(mapController.camera.zoom, 16);
    expect(markerPoints(), contains(questPoint));
    expect(markerPoints(), isNot(contains(otherQuestPoint)));
    expect(markerPoints(), isNot(contains(firstStepPoint)));
    expect(markerPoints(), isNot(contains(secondStepPoint)));
    expect(markerPoints(), isNot(contains(thirdStepPoint)));

    await tester.tap(find.text(AppStrings.questStop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.questStopConfirmationMessage), findsOneWidget);
    await tester.tap(find.text(AppStrings.questStopCancel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(questJourneyViewModel.activeProgress?.quest.id, 'quest-1');
    expect(markerPoints(), contains(questPoint));

    await tester.tap(find.text(AppStrings.questStop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    questJourneyViewModel.start(
      QuestProgress.fromJson({
        ...otherQuest,
        'status': 'available',
        'steps': [],
      }),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.questStopConfirm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(questJourneyViewModel.activeProgress?.quest.id, 'quest-2');

    await tester.tap(find.text(AppStrings.questStop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(AppStrings.questStopConfirm));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(questJourneyViewModel.activeProgress, isNull);
    expect(
      find.textContaining('Impossible de charger les quêtes'),
      findsNothing,
    );
    expect(markerPoints(), containsAll([questPoint, otherQuestPoint]));
  });

  testWidgets('parcourt les quêtes proches et centre la carte', (tester) async {
    final location = _FakeMapLocationViewModel();
    addTearDown(location.dispose);
    await tester.pumpWidget(
      MaterialApp(home: MapScreen(locationViewModel: location)),
    );
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final map = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!;
    Finder navigationButton(String tooltip) => find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == tooltip,
    );
    double slideOffset(String questId) => tester
        .widget<SlideTransition>(
          find
              .ancestor(
                of: find.byKey(ValueKey(questId)),
                matching: find.byType(SlideTransition),
              )
              .first,
        )
        .position
        .value
        .dx;
    expect(find.text('Quête'), findsOneWidget);
    expect(find.text(AppStrings.nearbyQuestPosition(1, 2)), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(navigationButton(AppStrings.nearbyQuestPrevious))
          .onPressed,
      isNull,
    );

    await tester.drag(find.text('Quête'), const Offset(-160, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expect(slideOffset('quest-2'), greaterThan(0));
    expect(slideOffset('quest-1'), lessThan(0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Autre quête'), findsOneWidget);
    expect(find.text(AppStrings.nearbyQuestPosition(2, 2)), findsOneWidget);
    expect(map.camera.center, const LatLng(48.857, 2.353));
    expect(map.camera.zoom, 16);
    expect(
      tester
          .widget<IconButton>(navigationButton(AppStrings.nearbyQuestNext))
          .onPressed,
      isNull,
    );

    location.updateLocation(
      const UserLocation(
        latitude: 48.857,
        longitude: 2.353,
        accuracyInMeters: 5,
      ),
    );
    await tester.pump();
    expect(find.text('Autre quête'), findsOneWidget);
    expect(map.camera.center, const LatLng(48.857, 2.353));

    await tester.tap(find.byTooltip(AppStrings.nearbyQuestNext));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Quête'), findsOneWidget);
    expect(map.camera.center, const LatLng(48.8566, 2.3522));
    await tester.drag(find.text('Quête'), const Offset(160, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));
    expect(slideOffset('quest-2'), lessThan(0));
    expect(slideOffset('quest-1'), greaterThan(0));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Autre quête'), findsOneWidget);

    await tester.tap(find.byType(QuestPanelDragHandle));
    await tester.pump();
    expect(find.text('Autre quête'), findsNothing);
    await tester.tap(find.text(AppStrings.nearbyQuestPanel));
    await tester.pump();
    expect(find.text('Autre quête'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'aucun résultat');
    await tester.pump();
    expect(find.text(AppStrings.nearbyQuestPanel), findsNothing);
    await tester.enterText(find.byType(TextField), 'Quête');
    await tester.pump();
    expect(find.text('Autre quête'), findsOneWidget);

    questJourneyViewModel.start(
      QuestProgress.fromJson({...quest, 'status': 'available', 'steps': []}),
    );
    await tester.pump();
    expect(find.text(AppStrings.nearbyQuestPanel), findsNothing);
    expect(find.text(AppStrings.questNoSteps), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('le panneau de quête à proximité reste réouvrable', (
    tester,
  ) async {
    var isExpanded = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => NearbyQuestPanel(
              isExpanded: isExpanded,
              onExpand: () => update(() => isExpanded = true),
              onCollapse: () => update(() => isExpanded = false),
              child: const SizedBox(height: 200, child: Text('Contenu')),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.text('Contenu'), const Offset(0, 150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text(AppStrings.nearbyQuestPanel), findsOneWidget);
    await tester.tap(find.text(AppStrings.nearbyQuestPanel));
    await tester.pump();
    expect(find.text('Contenu'), findsOneWidget);
  });
}

class _FakeMapLocationViewModel extends MapLocationViewModel {
  UserLocation _location = const UserLocation(
    latitude: 48.8566,
    longitude: 2.3522,
    accuracyInMeters: 5,
  );

  @override
  UserLocation get currentLocation => _location;

  @override
  UserLocationStatus get status => UserLocationStatus.tracking;

  @override
  Future<void> startTrackingIfAlreadyAllowed() async {}

  void updateLocation(UserLocation location) {
    _location = location;
    notifyListeners();
  }
}
