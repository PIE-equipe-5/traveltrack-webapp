import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/supabase_client.dart';

typedef QuestProgressRpc =
    Future<dynamic> Function(
      String functionName,
      Map<String, dynamic> parameters,
    );

class QuestProgressService {
  QuestProgressService({QuestProgressRpc? rpc}) : _rpc = rpc ?? _supabaseRpc;

  static const _requestTimeout = Duration(seconds: 15);
  final QuestProgressRpc _rpc;

  static Future<dynamic> _supabaseRpc(
    String functionName,
    Map<String, dynamic> parameters,
  ) async {
    if (supabase.auth.currentSession == null) {
      throw const QuestProgressException(AppStrings.questSessionExpired);
    }
    return await supabase.rpc(functionName, params: parameters);
  }

  Future<QuestProgress> fetchProgress(String questId) async {
    final response = await _call('get_quest_progress', {
      'target_quest_id': questId,
    });
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Réponse de progression invalide.');
    }
    return QuestProgress.fromJson(response);
  }

  Future<void> verifyLocation(
    QuestProgress progress,
    UserLocation location,
  ) async {
    final step =
        progress.nextStep ??
        (progress.steps.isNotEmpty ? progress.steps.last : null);
    await _call('verify_quest_location', {
      'target_quest_id': progress.quest.id,
      'target_step_id': step?.id,
      'user_latitude': location.latitude,
      'user_longitude': location.longitude,
    });
  }

  Future<dynamic> _call(
    String functionName,
    Map<String, dynamic> parameters,
  ) async {
    try {
      return await _rpc(functionName, parameters).timeout(_requestTimeout);
    } on PostgrestException catch (error) {
      final message = switch (error.code) {
        'P1007' => AppStrings.questSessionExpired,
        'P1001' => AppStrings.questInvalidLocation,
        'P1002' => AppStrings.questNotFound,
        'P1003' => AppStrings.questStepNotFound,
        'P1004' => AppStrings.questStepOutOfOrder,
        'P1005' => AppStrings.questStepRequired,
        'P1006' => AppStrings.questLocationTooFar,
        _ => null,
      };
      if (message == null) rethrow;
      throw QuestProgressException(message);
    }
  }
}

class QuestProgressException implements Exception {
  const QuestProgressException(this.message);
  final String message;
}
