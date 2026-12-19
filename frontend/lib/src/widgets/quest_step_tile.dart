import 'package:flutter/material.dart';
import 'package:traveltrack/src/models/quest_progress.dart';

class QuestStepTile extends StatelessWidget {
  const QuestStepTile({super.key, required this.step});

  final QuestStep step;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: step.isCompleted
            ? colors.primary
            : colors.primaryContainer,
        child: step.isCompleted
            ? Icon(Icons.check, color: colors.onPrimary)
            : Text('${step.number}'),
      ),
      title: Text(step.title),
      subtitle: Text(step.description),
    );
  }
}
