import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/finished_quest.dart';
import 'package:traveltrack/src/services/quest_history_service.dart';
import 'package:traveltrack/src/services/supabase_client.dart';

/// Quêtes réussies du joueur connecté, partagées par le profil, la carte et
/// la liste des quêtes. Se recharge quand le joueur change et après chaque
/// quête réussie.
class QuestHistoryViewModel extends ChangeNotifier {
  QuestHistoryViewModel({
    QuestHistoryService? service,
    String? Function()? currentUserId,
    Stream<AuthState>? authChanges,
  }) : _service = service ?? QuestHistoryService(),
       _currentUserId = currentUserId ?? (() => supabase.auth.currentUser?.id) {
    _authSubscription = (authChanges ?? supabase.auth.onAuthStateChange).listen(
      (_) => _onSessionChanged(),
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'Erreur de session',
          name: 'QuestHistoryViewModel',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
    _onSessionChanged();
  }

  final QuestHistoryService _service;
  final String? Function() _currentUserId;
  late final StreamSubscription<AuthState> _authSubscription;
  String? _loadedUserId;
  int _requestNumber = 0;
  bool _isDisposed = false;

  QuestHistorySummary _summary = const QuestHistorySummary([]);
  QuestHistorySummary get summary => _summary;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _hasLoaded = false;

  /// Au moins un chargement a réussi pour le joueur actuel.
  bool get hasLoaded => _hasLoaded;

  String? _error;
  String? get error => _error;

  bool isQuestFinished(String questId) =>
      _summary.finishedQuestIds.contains(questId);

  void _onSessionChanged() {
    final userId = _currentUserId();
    if (userId == _loadedUserId) return;
    _loadedUserId = userId;
    _requestNumber++;
    _summary = const QuestHistorySummary([]);
    _hasLoaded = false;
    _error = null;
    _isLoading = false;
    _notifyIfActive();
    if (userId != null) unawaited(refresh());
  }

  /// Recharge l'historique du joueur connecté.
  Future<void> refresh() async {
    final userId = _currentUserId();
    if (userId == null || _isDisposed) return;
    final requestNumber = ++_requestNumber;
    _isLoading = true;
    _error = null;
    _notifyIfActive();
    try {
      final finishedQuests = await _service.fetchFinishedQuests();
      if (_isDisposed ||
          requestNumber != _requestNumber ||
          userId != _currentUserId()) {
        return;
      }
      _summary = QuestHistorySummary(List.unmodifiable(finishedQuests));
      _hasLoaded = true;
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de charger les quêtes réussies',
        name: 'QuestHistoryViewModel',
        error: error,
        stackTrace: stackTrace,
      );
      if (_isDisposed || requestNumber != _requestNumber) return;
      _error = AppStrings.questHistoryLoadError;
    }
    _isLoading = false;
    _notifyIfActive();
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_authSubscription.cancel());
    super.dispose();
  }
}

final questHistoryViewModel = QuestHistoryViewModel();
