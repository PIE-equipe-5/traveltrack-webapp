import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

/// Crédits obligatoires des données de la carte (OpenMapTiles, OpenStreetMap).
class MapAttribution extends StatelessWidget {
  const MapAttribution({super.key});

  Future<void> _openLink(BuildContext context, String url) async {
    try {
      if (await launchUrl(Uri.parse(url))) return;
    } catch (error, stackTrace) {
      developer.log(
        "Impossible d'ouvrir l'attribution",
        name: 'MapAttribution',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.mapLinkOpenError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textStyle = TextStyle(fontSize: 10, color: colorScheme.onSurface);
    return Material(
      color: colorScheme.surface.withValues(alpha: 0.9),
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => _openLink(context, 'https://openmaptiles.org/'),
              child: Text(
                AppStrings.mapAttributionOpenMapTiles,
                style: textStyle,
              ),
            ),
            Text(AppStrings.mapAttributionSeparator, style: textStyle),
            InkWell(
              onTap: () =>
                  _openLink(context, 'https://www.openstreetmap.org/copyright'),
              child: Text(
                AppStrings.mapAttributionOpenStreetMap,
                style: textStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
