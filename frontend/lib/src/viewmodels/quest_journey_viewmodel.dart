import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/quest_progress_service.dart';
import 'package:traveltrack/src/services/supabase_client.dart';
import 'package:traveltrack/src/viewmodels/quest_history_viewmodel.dart';

class QuestJourneyViewModel extends ChangeNotifier {
  QuestJourneyViewModel({
    QuestProgressService? service,
    String? Function()? currentUserId,
    Stream<AuthState>? authChanges,
    this.onQuestFinished,
  }) : _service = service ?? QuestProgressService(),
       _currentUserId = currentUserId ?? (() => supabase.auth.currentUser?.id) {
    _authSubscription = (authChanges ?? supabase.auth.onAuthStateChange).listen(
      (event) {
        if (_ownerId != null && event.session?.user.id != _ownerId) stop();
      },
      onError: (Object error, StackTrace stackTrace) {
        developer.log(
          'Erreur de session',
          name: 'QuestJourneyViewModel',
          error: error,
          stackTrace: stackTrace,
        );
        if (_ownerId != null) stop();
      },
    );
  }

  final QuestProgressService _service;

  /// Appelé quand une validation fait passer la quête en « réussie ».
  final VoidCallback? onQuestFinished;
  final String? Function() _currentUserId;
  late final StreamSubscription<AuthState> _authSubscription;
  QuestProgress? _activeProgress;
  QuestProgress? get activeProgress => _activeProgress;
  String? _ownerId;
  String? _error;
  String? get error => _error;
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  int _revision = 0;
  int _startRevision = 0;
  int get startRevision => _startRevision;

  Future<QuestProgress> fetchProgress(String questId) async {
    final userId = _currentUserId();
    if (userId == null) {
      throw const QuestProgressException(AppStrings.questSessionExpired);
    }
    try {
      final progress = await _service.fetchProgress(questId);
      if (userId != _currentUserId()) {
        throw const QuestProgressException(AppStrings.questSessionExpired);
      }
      return progress;
    } on QuestProgressException {
      rethrow;
    } catch (error, stackTrace) {
      developer.log(
        'Erreur de chargement de la quête',
        name: 'QuestJourneyViewModel',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  bool start(QuestProgress progress) {
    final userId = _currentUserId();
    if (userId == null) {
      _error = AppStrings.questSessionExpired;
      notifyListeners();
      return false;
    }
    _revision++;
    _startRevision++;
    _ownerId = userId;
    _activeProgress = progress;
    _error = null;
    _isLoading = false;
    notifyListeners();
    return true;
  }

  void stop() {
    _revision++;
    _ownerId = null;
    _activeProgress = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Récupère la position de l'utilisateur avec [requestLocation] (qui peut
  /// demander l'autorisation et attendre la première mesure), puis la vérifie.
  Future<void> verifyCurrentLocation(
    Future<UserLocation?> Function() requestLocation,
  ) async {
    final progress = _activeProgress;
    if (progress == null || _isLoading || progress.status.isFinished) {
      return;
    }
    final revision = _revision;
    _isLoading = true;
    _error = null;
    notifyListeners();
    UserLocation? location;
    try {
      location = await requestLocation();
    } catch (error, stackTrace) {
      developer.log(
        'Position indisponible pour la validation',
        name: 'QuestJourneyViewModel',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (revision != _revision) return;
    _isLoading = false;
    await verify(location);
  }

  Future<void> verify(UserLocation? location) async {
    final progress = _activeProgress;
    if (progress == null || _isLoading || progress.status.isFinished) {
      return;
    }
    if (location == null) {
      _error = AppStrings.questLocationUnavailable;
      notifyListeners();
      return;
    }
    final revision = _revision;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      await _service.verifyLocation(progress, location);
      if (revision != _revision || _ownerId != _currentUserId()) return;
      final refreshed = await _service.fetchProgress(progress.quest.id);
      if (revision != _revision || _ownerId != _currentUserId()) {
        return;
      }
      _activeProgress = refreshed;
      if (refreshed.status.isFinished) onQuestFinished?.call();
    } on QuestProgressException catch (error) {
      if (revision == _revision) _error = error.message;
    } catch (error, stackTrace) {
      developer.log(
        'Erreur de validation GPS',
        name: 'QuestJourneyViewModel',
        error: error,
        stackTrace: stackTrace,
      );
      if (revision == _revision) _error = AppStrings.questValidationError;
    } finally {
      if (revision == _revision) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _revision++;
    unawaited(_authSubscription.cancel());
    super.dispose();
  }
}

final questJourneyViewModel = QuestJourneyViewModel(
  onQuestFinished: () => unawaited(questHistoryViewModel.refresh()),
);
