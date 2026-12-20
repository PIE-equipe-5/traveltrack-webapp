import 'package:flutter/material.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/widgets/quest_step_badge.dart';

/// Ligne d'une étape dans la liste des étapes d'une quête.
class QuestStepTile extends StatelessWidget {
  const QuestStepTile({super.key, required this.step});

  final QuestStep step;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ExcludeSemantics(child: QuestStepBadge(step: step, size: 40)),
      title: Text(step.title),
      subtitle: Text(step.description),
    );
  }
}
