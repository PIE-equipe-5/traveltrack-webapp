import 'package:flutter/foundation.dart';
import 'package:traveltrack/src/models/coordinates.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/viewmodels/location_picker_viewmodel.dart';

typedef LocationPickerFactory = LocationPickerViewModel Function();

class QuestStepDraft {
  QuestStepDraft({required this.locationPicker});

  /// Recherche de lieu et position actuelle pour placer cette étape.
  final LocationPickerViewModel locationPicker;

  String title = '';
  String description = '';
  String latitude = '';
  String longitude = '';
  String radius = '100';

  NewQuestStep toQuestStep() => NewQuestStep(
    title: title.trim(),
    description: description.trim(),
    lat: Coordinates.parse(latitude)!,
    lng: Coordinates.parse(longitude)!,
    validationRadiusMeters: int.parse(radius.trim()),
  );
}

class AddQuestViewModel extends ChangeNotifier {
  AddQuestViewModel({LocationPickerFactory? createLocationPicker})
    : _createLocationPicker =
          createLocationPicker ?? LocationPickerViewModel.new {
    questLocationPicker = _createLocationPicker();
  }

  final LocationPickerFactory _createLocationPicker;

  /// Recherche d'adresse et position actuelle pour le lieu de départ.
  late final LocationPickerViewModel questLocationPicker;

  final List<QuestStepDraft> _steps = [];
  List<QuestStepDraft> get steps => List.unmodifiable(_steps);
  bool get canAddStep => _steps.length < NewQuest.maxSteps;

  void addStep() {
    if (!canAddStep) return;
    _steps.add(QuestStepDraft(locationPicker: _createLocationPicker()));
    notifyListeners();
  }

  void removeStep(QuestStepDraft step) {
    if (!_steps.remove(step)) return;
    notifyListeners();
    step.locationPicker.dispose();
  }

  @override
  void dispose() {
    questLocationPicker.dispose();
    for (final step in _steps) {
      step.locationPicker.dispose();
    }
    super.dispose();
  }
}
