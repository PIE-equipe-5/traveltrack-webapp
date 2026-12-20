import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';

/// Pastille ronde d'une étape de quête : son numéro tant qu'elle n'est pas
/// validée, une coche une fois validée. Utilisée sur la carte et dans la
/// liste des étapes.
class QuestStepBadge extends StatelessWidget {
  const QuestStepBadge({super.key, required this.step, this.size = 38});

  final QuestStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      label: AppStrings.questStepMarker(step.number),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: step.isCompleted ? colorScheme.primary : colorScheme.surface,
          shape: BoxShape.circle,
          border: Border.all(color: colorScheme.primary, width: 3),
        ),
        alignment: Alignment.center,
        child: step.isCompleted
            ? Icon(Icons.check, color: colorScheme.onPrimary, size: size * 0.5)
            : Text(
                '${step.number}',
                style: TextStyle(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
