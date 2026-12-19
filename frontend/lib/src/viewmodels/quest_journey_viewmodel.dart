import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/quest_progress_service.dart';
import 'package:traveltrack/src/services/supabase_client.dart';

class QuestJourneyViewModel extends ChangeNotifier {
  QuestJourneyViewModel({
    QuestProgressService? service,
    String? Function()? currentUserId,
    Stream<AuthState>? authChanges,
  }) : _service = service ?? QuestProgressService(),
       _currentUserId = currentUserId ?? (() => supabase.auth.currentUser?.id) {
    _authSubscription = (authChanges ?? supabase.auth.onAuthStateChange).listen(
      (event) {
        if (_ownerId != null && event.session?.user.id != _ownerId) stop();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Erreur de session : $error\n$stackTrace');
        if (_ownerId != null) stop();
      },
    );
  }

  final QuestProgressService _service;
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
      debugPrint('Erreur de chargement de la quête : $error\n$stackTrace');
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

  Future<void> verify(UserLocation? location) async {
    final progress = _activeProgress;
    if (progress == null || _isLoading) return;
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
    } on QuestProgressException catch (error) {
      if (revision == _revision) _error = error.message;
    } catch (error, stackTrace) {
      debugPrint('Erreur de validation GPS : $error\n$stackTrace');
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

final questJourneyViewModel = QuestJourneyViewModel();
