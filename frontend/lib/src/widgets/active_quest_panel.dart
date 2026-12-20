import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/widgets/nearby_quest_panel.dart';
import 'package:traveltrack/src/widgets/quest_success_banner.dart';
import 'package:traveltrack/src/widgets/quest_step_tile.dart';

/// Panneau de la quête en cours, affiché en bas de la carte : étapes,
/// validation de la position et arrêt de la quête.
class ActiveQuestPanel extends StatelessWidget {
  const ActiveQuestPanel({
    super.key,
    required this.progress,
    required this.isVerifying,
    required this.errorMessage,
    required this.onCollapse,
    required this.onVerify,
    required this.onStop,
  });

  final QuestProgress progress;
  final bool isVerifying;
  final String? errorMessage;
  final VoidCallback onCollapse;
  final VoidCallback onVerify;

  /// Appelé une fois l'arrêt confirmé dans la boîte de dialogue.
  final VoidCallback onStop;

  void _confirmStop(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(AppStrings.questStopConfirmationTitle),
        content: const Text(AppStrings.questStopConfirmationMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(AppStrings.questStopCancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onStop();
            },
            child: const Text(AppStrings.questStopConfirm),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFinished = progress.status.isFinished;
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: 4,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.48,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QuestPanelDragHandle(
              onTap: onCollapse,
              label: AppStrings.questPanelCollapse,
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            progress.quest.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isFinished)
                          TextButton(
                            onPressed: () => _confirmStop(context),
                            child: const Text(AppStrings.questStop),
                          ),
                      ],
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (progress.steps.isNotEmpty)
                              for (final step in progress.steps)
                                QuestStepTile(step: step)
                            else
                              _QuestWithoutStepsDetails(
                                progress: progress,
                                showDirections: !isFinished,
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (isFinished) ...[
                      const SizedBox(height: 8),
                      QuestSuccessBanner(experience: progress.quest.xp),
                    ],
                    if (errorMessage != null)
                      Text(
                        errorMessage!,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    if (isFinished) ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: onStop,
                        child: const Text(AppStrings.questFinish),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: isVerifying ? null : onVerify,
                        child: isVerifying
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(AppStrings.questValidateLocation),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Détails d'une quête sans étapes : il suffit de rejoindre son lieu.
class _QuestWithoutStepsDetails extends StatelessWidget {
  const _QuestWithoutStepsDetails({
    required this.progress,
    required this.showDirections,
  });

  final QuestProgress progress;
  final bool showDirections;

  @override
  Widget build(BuildContext context) {
    final quest = progress.quest;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDirections) const Text(AppStrings.questNoSteps),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          children: [
            Text(quest.category.label),
            Text(AppStrings.questExperience(quest.xp)),
          ],
        ),
        if (quest.description.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(quest.description),
        ],
        if (quest.startAddress.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 4),
              Expanded(child: Text(quest.startAddress)),
            ],
          ),
        ],
      ],
    );
  }
}
