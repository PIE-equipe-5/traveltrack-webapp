import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/quest_progress_service.dart';
import 'package:traveltrack/src/viewmodels/quest_journey_viewmodel.dart';

Map<String, dynamic> questJson({
  String status = 'available',
  bool firstCompleted = false,
}) => {
  'id': 'quest-id',
  'title': 'Quête',
  'category': 'nature',
  'description': 'Description',
  'xp': 10,
  'image_url': null,
  'lat': 48.0,
  'lng': 2.0,
  'start_address': 'Paris',
  'validation_radius_meters': 100,
  'status': status,
  'steps': [
    {
      'id': 'step-2',
      'step_number': 2,
      'title': 'Deuxième',
      'description': 'Suite',
      'lat': 48.1,
      'lng': 2.1,
      'is_completed': false,
    },
    {
      'id': 'step-1',
      'step_number': 1,
      'title': 'Première',
      'description': 'Départ',
      'lat': 48.0,
      'lng': 2.0,
      'is_completed': firstCompleted,
    },
  ],
};

QuestProgressService service(QuestProgressRpc rpc) =>
    QuestProgressService(rpc: rpc);

QuestJourneyViewModel journey(QuestProgressService progressService) =>
    QuestJourneyViewModel(
      service: progressService,
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );

const location = UserLocation(
  latitude: 48.0,
  longitude: 2.0,
  accuracyInMeters: 10,
);

void main() {
  test('valide la prochaine étape et recharge sa progression', () async {
    final requests = <String>[];
    final progressService = service((functionName, parameters) async {
      requests.add(functionName);
      if (functionName == 'verify_quest_location') {
        expect(parameters, {
          'target_quest_id': 'quest-id',
          'target_step_id': 'step-1',
          'user_latitude': 48.0,
          'user_longitude': 2.0,
        });
        return null;
      }
      return questJson(status: 'in_progress', firstCompleted: true);
    });
    final viewModel = journey(progressService);
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(questJson()));
    expect(viewModel.activeProgress!.nextStep!.id, 'step-1');

    await viewModel.verify(location);

    expect(viewModel.activeProgress!.nextStep!.id, 'step-2');
    expect(viewModel.activeProgress!.status, QuestProgressStatus.inProgress);
    expect(requests, ['verify_quest_location', 'get_quest_progress']);
    viewModel.stop();
    expect(viewModel.activeProgress, isNull);
  });

  test('affiche le refus GPS sans modifier la progression', () async {
    final viewModel = journey(
      service(
        (_, _) async => throw const PostgrestException(
          message: 'location_too_far',
          code: 'P1006',
        ),
      ),
    );
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(questJson()));

    await viewModel.verify(location);

    expect(viewModel.error, 'Tu es trop loin du point de validation.');
    expect(viewModel.activeProgress!.nextStep!.id, 'step-1');
    expect(viewModel.isLoading, isFalse);
  });

  test(
    'valide le point de la quête si elle ne contient aucune étape',
    () async {
      final quest = questJson()..['steps'] = [];
      final viewModel = journey(
        service((functionName, parameters) async {
          if (functionName == 'verify_quest_location') {
            expect(parameters['target_step_id'], isNull);
            return null;
          }
          return {...quest, 'status': 'location_verified'};
        }),
      );
      addTearDown(viewModel.dispose);
      viewModel.start(QuestProgress.fromJson(quest));

      await viewModel.verify(location);

      expect(
        viewModel.activeProgress!.status,
        QuestProgressStatus.locationVerified,
      );
    },
  );

  test('efface la quête active à la déconnexion', () async {
    final authChanges = StreamController<AuthState>.broadcast();
    final viewModel = QuestJourneyViewModel(
      service: service((_, _) async => <String, dynamic>{}),
      currentUserId: () => 'user-id',
      authChanges: authChanges.stream,
    );
    addTearDown(() async {
      viewModel.dispose();
      await authChanges.close();
    });
    viewModel.start(QuestProgress.fromJson(questJson()));

    authChanges.add(AuthState(AuthChangeEvent.signedOut, null));
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.activeProgress, isNull);
  });

  test('ne démarre pas une quête après expiration de session', () {
    final viewModel = QuestJourneyViewModel(
      service: service((_, _) async => <String, dynamic>{}),
      currentUserId: () => null,
      authChanges: const Stream<AuthState>.empty(),
    );
    addTearDown(viewModel.dispose);

    expect(viewModel.start(QuestProgress.fromJson(questJson())), isFalse);
    expect(viewModel.activeProgress, isNull);
    expect(viewModel.error, isNotNull);
  });

  test('arrêter pendant une vérification ne réactive pas la quête', () async {
    final pending = Completer<dynamic>();
    final viewModel = journey(service((_, _) => pending.future));
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(questJson()));

    final verification = viewModel.verify(location);
    viewModel.stop();
    pending.complete(null);
    await verification;

    expect(viewModel.activeProgress, isNull);
    expect(viewModel.isLoading, isFalse);
  });

  test('attend la position avant de valider', () async {
    final requests = <String>[];
    final viewModel = journey(
      service((functionName, parameters) async {
        requests.add(functionName);
        if (functionName == 'verify_quest_location') {
          expect(parameters['user_latitude'], 48.0);
          return null;
        }
        return questJson(status: 'in_progress', firstCompleted: true);
      }),
    );
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(questJson()));
    final locationCompleter = Completer<UserLocation?>();

    final verification = viewModel.verifyCurrentLocation(
      () => locationCompleter.future,
    );
    expect(viewModel.isLoading, isTrue);
    expect(requests, isEmpty);

    locationCompleter.complete(location);
    await verification;

    expect(requests, ['verify_quest_location', 'get_quest_progress']);
    expect(viewModel.activeProgress!.nextStep!.id, 'step-2');
    expect(viewModel.isLoading, isFalse);
  });

  test('affiche une erreur si la position reste indisponible', () async {
    final requests = <String>[];
    final viewModel = journey(
      service((functionName, _) async {
        requests.add(functionName);
        return null;
      }),
    );
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(questJson()));

    await viewModel.verifyCurrentLocation(() async => null);

    expect(
      viewModel.error,
      'Active la localisation et attends une position avant de valider.',
    );
    expect(requests, isEmpty);
    expect(viewModel.isLoading, isFalse);
  });

  test('ne revalide pas une quête dont la position est déjà vérifiée', () async {
    final requests = <String>[];
    final viewModel = journey(
      service((functionName, _) async {
        requests.add(functionName);
        return null;
      }),
    );
    addTearDown(viewModel.dispose);
    viewModel.start(
      QuestProgress.fromJson(questJson(status: 'location_verified')),
    );

    await viewModel.verify(location);

    expect(requests, isEmpty);
  });

  test('prévient quand une validation rend la quête réussie', () async {
    final quest = questJson()..['steps'] = [];
    var finishedNotificationCount = 0;
    final viewModel = QuestJourneyViewModel(
      service: service((functionName, _) async {
        if (functionName == 'verify_quest_location') return null;
        return {...quest, 'status': 'location_verified'};
      }),
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
      onQuestFinished: () => finishedNotificationCount++,
    );
    addTearDown(viewModel.dispose);
    viewModel.start(QuestProgress.fromJson(quest));

    await viewModel.verify(location);

    expect(viewModel.activeProgress!.status.isFinished, isTrue);
    expect(finishedNotificationCount, 1);
  });
}
