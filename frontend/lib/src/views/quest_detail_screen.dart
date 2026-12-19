import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/services/quest_progress_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/quest_journey_viewmodel.dart';
import 'package:traveltrack/src/widgets/quest_image.dart';
import 'package:traveltrack/src/widgets/quest_step_tile.dart';

class QuestDetailScreen extends StatefulWidget {
  const QuestDetailScreen({
    super.key,
    required this.questId,
    this.journey,
    this.locationViewModel,
  });

  final String questId;
  final QuestJourneyViewModel? journey;
  final MapLocationViewModel? locationViewModel;

  @override
  State<QuestDetailScreen> createState() => _QuestDetailScreenState();
}

class _QuestDetailScreenState extends State<QuestDetailScreen> {
  static const _imageHeight = 260.0;
  static const _imageOverlap = 20.0;

  late Future<QuestProgress> _progress;
  late MapLocationViewModel _locationViewModel;
  QuestJourneyViewModel get _journey => widget.journey ?? questJourneyViewModel;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
    _loadProgress();
  }

  @override
  void didUpdateWidget(QuestDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questId != widget.questId ||
        oldWidget.journey != widget.journey) {
      _loadProgress();
    }
    if (oldWidget.locationViewModel != widget.locationViewModel) {
      if (oldWidget.locationViewModel == null) _locationViewModel.dispose();
      _initializeLocation();
    }
  }

  void _initializeLocation() {
    _locationViewModel = widget.locationViewModel ?? MapLocationViewModel();
    unawaited(_locationViewModel.startTrackingIfAlreadyAllowed());
  }

  @override
  void dispose() {
    if (widget.locationViewModel == null) _locationViewModel.dispose();
    super.dispose();
  }

  void _loadProgress() {
    _progress = _journey.fetchProgress(widget.questId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: FutureBuilder<QuestProgress>(
              future: _progress,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final error = snapshot.error;
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error is QuestProgressException
                              ? error.message
                              : AppStrings.questProgressError,
                        ),
                        TextButton(
                          onPressed: () => setState(_loadProgress),
                          child: const Text(AppStrings.questRetry),
                        ),
                      ],
                    ),
                  );
                }
                final progress = snapshot.requireData;
                final quest = progress.quest;
                final completed =
                    progress.status == QuestProgressStatus.completed;
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Stack(
                          children: [
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: QuestImage(
                                imageUrl: quest.imageUrl,
                                height: _imageHeight,
                                width: double.infinity,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                top: _imageHeight - _imageOverlap,
                              ),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(24),
                                  ),
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Chip(label: Text(quest.category.label)),
                                    const SizedBox(height: 6),
                                    Text(
                                      quest.title,
                                      style: theme.textTheme.headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.location_on_outlined,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(quest.startAddress),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    ListenableBuilder(
                                      listenable: _locationViewModel,
                                      builder: (context, _) {
                                        final distance = _locationViewModel
                                            .distanceInMetersTo(
                                              latitude: quest.lat,
                                              longitude: quest.lng,
                                            );
                                        final distanceLabel = distance != null
                                            ? AppStrings.questDistanceValue(
                                                distance,
                                              )
                                            : _locationViewModel.status ==
                                                  UserLocationStatus.locating
                                            ? AppStrings.questDistanceLoading
                                            : AppStrings
                                                  .questDistanceUnavailable;
                                        return IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              Expanded(
                                                child: _QuestMetric(
                                                  icon: Icons.near_me_outlined,
                                                  label:
                                                      AppStrings.questDistance,
                                                  value: distanceLabel,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: _QuestMetric(
                                                  icon: Icons.flag_outlined,
                                                  label: AppStrings.questSteps,
                                                  value:
                                                      '${progress.steps.length}',
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: _QuestMetric(
                                                  icon: Icons.bolt,
                                                  label: AppStrings.questGain,
                                                  value:
                                                      AppStrings.questExperience(
                                                        quest.xp,
                                                      ),
                                                  highlighted: true,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                    if (quest.description.isNotEmpty) ...[
                                      const SizedBox(height: 16),
                                      Text(
                                        quest.description,
                                        style: theme.textTheme.bodyLarge,
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    Text(
                                      AppStrings.questMission,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    if (progress.steps.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 12,
                                        ),
                                        child: Text(AppStrings.questNoSteps),
                                      ),
                                    for (final step in progress.steps)
                                      QuestStepTile(step: step),
                                    if (progress.status ==
                                        QuestProgressStatus.locationVerified)
                                      const Text(
                                        AppStrings.questLocationVerified,
                                      ),
                                    if (completed)
                                      const Text(AppStrings.questCompleted),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!completed)
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                              ),
                              onPressed: () {
                                if (!_journey.start(progress)) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        _journey.error ??
                                            AppStrings.questSessionExpired,
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                context.go('/map');
                              },
                              child: Text(
                                progress.status == QuestProgressStatus.available
                                    ? AppStrings.questStart
                                    : AppStrings.questResume,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            top: 0,
            left: 12,
            child: SafeArea(
              child: Material(
                color: theme.colorScheme.surface,
                shape: const CircleBorder(),
                elevation: 3,
                child: IconButton(
                  tooltip: AppStrings.backButtonTooltip,
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/map');
                    }
                  },
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestMetric extends StatelessWidget {
  const _QuestMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: highlighted ? colors.primaryContainer : colors.surface,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: highlighted ? colors.onPrimaryContainer : colors.onSurface,
          ),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.labelSmall),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: highlighted ? colors.onPrimaryContainer : colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
