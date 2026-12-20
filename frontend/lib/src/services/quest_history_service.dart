import 'package:traveltrack/src/models/finished_quest.dart';
import 'package:traveltrack/src/services/supabase_client.dart';

typedef QuestHistoryRpc = Future<dynamic> Function(String functionName);

/// Quêtes réussies du joueur connecté (fonction SQL `get_my_finished_quests`,
/// voir backend/supabase/006_finished_quests.sql).
class QuestHistoryService {
  QuestHistoryService({QuestHistoryRpc? rpc}) : _rpc = rpc ?? _supabaseRpc;

  static const _requestTimeout = Duration(seconds: 15);
  final QuestHistoryRpc _rpc;

  static Future<dynamic> _supabaseRpc(String functionName) =>
      supabase.rpc(functionName);

  Future<List<FinishedQuest>> fetchFinishedQuests() async {
    final response = await _rpc(
      'get_my_finished_quests',
    ).timeout(_requestTimeout);
    if (response is! List) {
      throw const FormatException('Réponse de l’historique invalide.');
    }
    return response
        .whereType<Map<String, dynamic>>()
        .map(FinishedQuest.fromJson)
        .toList(growable: false);
  }
}
