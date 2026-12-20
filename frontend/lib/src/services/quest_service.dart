import 'package:flutter/foundation.dart';

import 'package:traveltrack/src/models/user_role.dart';

import '../models/quest.dart';
import 'supabase_client.dart';

class QuestService {
  static final ValueNotifier<int> _revision = ValueNotifier(0);
  static ValueListenable<int> get changes => _revision;

  static void _requireSession() {
    if (supabase.auth.currentSession == null) {
      throw StateError('Connectez-vous pour accéder aux quêtes.');
    }
  }

  static Future<List<Quest>> fetchQuests() async {
    _requireSession();
    final rows = await supabase.from('quests').select();
    return rows.map(Quest.fromJson).toList();
  }

  static Future<Quest> fetchQuest(String id) async {
    _requireSession();
    final row = await supabase
        .from('quests')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw StateError('Cette quête est introuvable ou inaccessible.');
    }
    return Quest.fromJson(row);
  }

  static Future<void> createQuest(NewQuest quest) async {
    _requireSession();
    final userRole = UserRole.fromAppMetadata(
      supabase.auth.currentUser?.appMetadata,
    );
    if (!userRole.canCreateQuests) {
      throw StateError(
        'La création de quêtes est réservée aux administrateurs et aux éditeurs.',
      );
    }
    if (quest.steps.length > NewQuest.maxSteps) {
      throw ArgumentError('Une quête ne peut pas avoir plus de cinq étapes.');
    }
    await supabase.rpc(
      'create_quest_with_steps',
      params: {
        'quest_input': quest.toJson(),
        'step_inputs': quest.steps.map((step) => step.toJson()).toList(),
      },
    );
    _revision.value++;
  }
}
