import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';

class NearbyQuestPanel extends StatefulWidget {
  const NearbyQuestPanel({
    super.key,
    required this.isExpanded,
    required this.onExpand,
    required this.onCollapse,
    required this.child,
    this.collapsedLabel,
    this.dismissKey = const ValueKey('nearby-quest-sheet'),
  });

  final bool isExpanded;
  final VoidCallback onExpand;
  final VoidCallback onCollapse;
  final Widget child;

  /// Texte du bandeau replié ; « Quête à proximité » par défaut.
  final String? collapsedLabel;
  final Key dismissKey;

  @override
  State<NearbyQuestPanel> createState() => _NearbyQuestPanelState();
}

class _NearbyQuestPanelState extends State<NearbyQuestPanel> {
  double _dragDistance = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.isExpanded) {
      return Dismissible(
        key: widget.dismissKey,
        direction: DismissDirection.down,
        resizeDuration: null,
        onDismissed: (_) => widget.onCollapse(),
        child: widget.child,
      );
    }

    return Center(
      child: GestureDetector(
        onVerticalDragStart: (_) => _dragDistance = 0,
        onVerticalDragUpdate: (details) => _dragDistance += details.delta.dy,
        onVerticalDragEnd: (details) {
          if (_dragDistance < -20 || (details.primaryVelocity ?? 0) < -100) {
            widget.onExpand();
          }
        },
        child: Material(
          color: Theme.of(context).colorScheme.surface,
          elevation: 4,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: InkWell(
            onTap: widget.onExpand,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.keyboard_arrow_up, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.collapsedLabel ?? AppStrings.nearbyQuestPanel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class QuestPanelDragHandle extends StatelessWidget {
  const QuestPanelDragHandle({
    super.key,
    required this.onTap,
    required this.label,
  });

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 72,
              height: 32,
              child: Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
