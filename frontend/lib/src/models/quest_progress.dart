import 'package:traveltrack/src/models/quest.dart';

enum QuestProgressStatus {
  available,
  inProgress,
  locationVerified,
  completed;

  /// Quête réussie. Tant que la validation par photo n'existe pas, une
  /// position validée suffit.
  bool get isFinished => this == locationVerified || this == completed;
}

class QuestStep {
  const QuestStep({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.isCompleted,
  });

  final String id;
  final int number;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final bool isCompleted;

  factory QuestStep.fromJson(Map<String, dynamic> json) => QuestStep(
    id: json['id'] as String,
    number: json['step_number'] as int,
    title: json['title'] as String,
    description: json['description'] as String,
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lng'] as num).toDouble(),
    isCompleted: json['is_completed'] as bool,
  );
}

class QuestProgress {
  const QuestProgress({
    required this.quest,
    required this.steps,
    required this.status,
  });

  final Quest quest;
  final List<QuestStep> steps;
  final QuestProgressStatus status;

  QuestStep? get nextStep {
    for (final step in steps) {
      if (!step.isCompleted) return step;
    }
    return null;
  }

  factory QuestProgress.fromJson(Map<String, dynamic> json) {
    final status = switch (json['status']) {
      'available' => QuestProgressStatus.available,
      'in_progress' => QuestProgressStatus.inProgress,
      'location_verified' => QuestProgressStatus.locationVerified,
      'completed' => QuestProgressStatus.completed,
      _ => throw const FormatException('Statut de progression inconnu'),
    };
    final steps =
        (json['steps'] as List<dynamic>)
            .map((step) => QuestStep.fromJson(step as Map<String, dynamic>))
            .toList()
          ..sort((first, second) => first.number.compareTo(second.number));
    return QuestProgress(
      quest: Quest.fromJson(json),
      steps: List.unmodifiable(steps),
      status: status,
    );
  }
}
