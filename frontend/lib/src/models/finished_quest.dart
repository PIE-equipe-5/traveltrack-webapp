import 'package:traveltrack/src/models/quest.dart';

/// Quête réussie par le joueur, telle qu'affichée dans son profil.
class FinishedQuest {
  const FinishedQuest({
    required this.questId,
    required this.title,
    required this.category,
    required this.experience,
    required this.imageUrl,
    required this.finishedAt,
  });

  final String questId;
  final String title;
  final QuestCategory category;
  final int experience;

  /// Vide si la quête n'a pas d'image (l'image par défaut s'affiche alors).
  final String imageUrl;
  final DateTime finishedAt;

  /// Lit une ligne renvoyée par la fonction SQL `get_my_finished_quests`.
  factory FinishedQuest.fromJson(Map<String, dynamic> json) => FinishedQuest(
    questId: json['quest_id'] as String,
    title: json['title'] as String,
    category: QuestCategoryX.fromString(json['category'] as String?),
    experience: (json['xp'] as num?)?.toInt() ?? 0,
    imageUrl: json['image_url'] as String? ?? '',
    finishedAt: DateTime.parse(json['finished_at'] as String).toLocal(),
  );
}

/// Résumé de la progression du joueur à partir de ses quêtes réussies.
class QuestHistorySummary {
  const QuestHistorySummary(this.finishedQuests);

  final List<FinishedQuest> finishedQuests;

  int get finishedQuestCount => finishedQuests.length;

  int get totalExperience => finishedQuests.fold(
    0,
    (total, finishedQuest) => total + finishedQuest.experience,
  );

  Set<String> get finishedQuestIds =>
      finishedQuests.map((finishedQuest) => finishedQuest.questId).toSet();
}
