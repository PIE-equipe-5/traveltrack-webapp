import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:traveltrack/src/constants/app_colors.dart';
import 'package:traveltrack/src/constants/app_strings.dart';

/// Fond de carte vectoriel (style `assets/map_style.json`, tuiles OpenFreeMap).
/// À placer en premier enfant d'un `FlutterMap`.
class VectorMapBackground extends StatefulWidget {
  const VectorMapBackground({super.key});

  @override
  State<VectorMapBackground> createState() => _VectorMapBackgroundState();
}

class _VectorMapBackgroundState extends State<VectorMapBackground> {
  vt.Style? _style;
  vt.Theme? _baseTheme;
  vt.Theme? _monumentTheme;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    setState(() => _error = null);
    try {
      final style = await vt.StyleReader(
        uri: 'asset://assets/map_style.json',
        logger: const vt.Logger.console(),
      ).read();
      if (!mounted) {
        style.dispose();
        return;
      }
      final layers = style.theme.layers;
      final baseTheme = vt.Theme(
        id: '${style.theme.id}-base',
        layers: layers.where((layer) => layer.id != 'monument-names').toList(),
        light: style.theme.light,
      );
      final monumentTheme = vt.Theme(
        id: '${style.theme.id}-monuments',
        layers: layers.where((layer) => layer.id == 'monument-names').toList(),
      );
      setState(() {
        _style = style;
        _baseTheme = baseTheme;
        _monumentTheme = monumentTheme;
      });
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de charger le fond de carte',
        name: 'VectorMapBackground',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _style?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = _style;
    final baseTheme = _baseTheme;
    final monumentTheme = _monumentTheme;
    if (style != null && baseTheme != null && monumentTheme != null) {
      return Stack(
        children: [
          vt.VectorTileLayer(
            theme: baseTheme,
            tileProviders: style.providers,
            glyphs: style.glyphs,
            sprites: style.sprites,
            logger: const vt.Logger.console(),
          ),
          if (MapCamera.of(context).zoom >= 14)
            vt.VectorTileLayer(
              theme: monumentTheme,
              tileProviders: style.providers,
              glyphs: style.glyphs,
              sprites: style.sprites,
              tileOffset: vt.TileOffset.none,
              logger: const vt.Logger.console(),
            ),
        ],
      );
    }
    if (_error != null) {
      return ColoredBox(
        color: AppColors.mapBackground,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(AppStrings.mapBackgroundLoadError),
              TextButton(
                onPressed: _loadStyle,
                child: const Text(AppStrings.questRetry),
              ),
            ],
          ),
        ),
      );
    }
    return const ColoredBox(
      color: AppColors.mapBackground,
      child: Center(child: CircularProgressIndicator()),
    );
  }
}
