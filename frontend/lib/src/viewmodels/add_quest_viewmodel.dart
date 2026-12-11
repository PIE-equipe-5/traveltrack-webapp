import 'package:flutter/foundation.dart';
import 'package:traveltrack/src/models/quest.dart';

class QuestStepDraft {
  String title = '';
  String description = '';
  String latitude = '';
  String longitude = '';
  String radius = '100';

  NewQuestStep toQuestStep() => NewQuestStep(
    title: title.trim(),
    description: description.trim(),
    lat: double.parse(latitude.trim().replaceAll(',', '.')),
    lng: double.parse(longitude.trim().replaceAll(',', '.')),
    validationRadiusMeters: int.parse(radius.trim()),
  );
}

class AddQuestViewModel extends ChangeNotifier {
  final List<QuestStepDraft> _steps = [];
  List<QuestStepDraft> get steps => List.unmodifiable(_steps);
  bool get canAddStep => _steps.length < NewQuest.maxSteps;

  void addStep() {
    if (!canAddStep) return;
    _steps.add(QuestStepDraft());
    notifyListeners();
  }

  void removeStep(QuestStepDraft step) {
    _steps.remove(step);
    notifyListeners();
  }
}
