import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/services/quest_history_service.dart';
import 'package:traveltrack/src/viewmodels/quest_history_viewmodel.dart';

Map<String, dynamic> _finishedQuestJson(String questId, int experience) => {
  'quest_id': questId,
  'title': 'Quête $questId',
  'category': 'histoire',
  'xp': experience,
  'image_url': null,
  'status': 'location_verified',
  'finished_at': '2026-12-20T17:30:00Z',
};

void main() {
  test('charge les quêtes réussies et calcule les statistiques', () async {
    final viewModel = QuestHistoryViewModel(
      service: QuestHistoryService(
        rpc: (_) async => [
          _finishedQuestJson('quest-1', 120),
          _finishedQuestJson('quest-2', 30),
        ],
      ),
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );
    addTearDown(viewModel.dispose);
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.hasLoaded, isTrue);
    expect(viewModel.summary.finishedQuestCount, 2);
    expect(viewModel.summary.totalExperience, 150);
    expect(viewModel.isQuestFinished('quest-1'), isTrue);
    expect(viewModel.isQuestFinished('quest-3'), isFalse);
    expect(
      viewModel.summary.finishedQuests.first.category,
      QuestCategory.histoire,
    );
  });

  test('vide l’historique quand le joueur change', () async {
    String? userId = 'alice';
    final authChanges = StreamController<AuthState>.broadcast();
    final viewModel = QuestHistoryViewModel(
      service: QuestHistoryService(
        rpc: (_) async =>
            userId == 'alice' ? [_finishedQuestJson('quest-1', 120)] : [],
      ),
      currentUserId: () => userId,
      authChanges: authChanges.stream,
    );
    addTearDown(() async {
      viewModel.dispose();
      await authChanges.close();
    });
    await Future<void>.delayed(Duration.zero);
    expect(viewModel.summary.finishedQuestCount, 1);

    userId = null;
    authChanges.add(AuthState(AuthChangeEvent.signedOut, null));
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.summary.finishedQuestCount, 0);
    expect(viewModel.hasLoaded, isFalse);
  });

  test('affiche une erreur si le chargement échoue', () async {
    final viewModel = QuestHistoryViewModel(
      service: QuestHistoryService(
        rpc: (_) async => throw Exception('hors ligne'),
      ),
      currentUserId: () => 'user-id',
      authChanges: const Stream<AuthState>.empty(),
    );
    addTearDown(viewModel.dispose);
    await Future<void>.delayed(Duration.zero);

    expect(viewModel.error, AppStrings.questHistoryLoadError);
    expect(viewModel.isLoading, isFalse);
  });
}
