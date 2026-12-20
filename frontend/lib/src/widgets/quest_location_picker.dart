import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/address_suggestion.dart';
import 'package:traveltrack/src/models/coordinates.dart';
import 'package:traveltrack/src/viewmodels/location_picker_viewmodel.dart';
import 'package:traveltrack/src/widgets/map_attribution.dart';
import 'package:traveltrack/src/widgets/vector_map_background.dart';

/// Choix d'un lieu dans un formulaire : recherche d'adresse avec suggestions,
/// petite carte où placer le point, bouton « Utiliser ma position », et les
/// champs latitude / longitude, remplis automatiquement mais modifiables.
///
/// Les champs restent la source de vérité : le formulaire lit leurs
/// contrôleurs comme avant.
class QuestLocationPicker extends StatefulWidget {
  const QuestLocationPicker({
    super.key,
    required this.viewModel,
    required this.addressController,
    required this.latitudeController,
    required this.longitudeController,
    required this.addressLabel,
    required this.latitudeLabel,
    required this.longitudeLabel,
    required this.latitudeValidator,
    required this.longitudeValidator,
    this.addressValidator,
    this.enabled = true,
    this.autovalidateMode,
    this.fallbackCenter = defaultMapCenter,
    this.mapBackground = const VectorMapBackground(),
  });

  /// Paris, ville pilote : centre de la carte tant qu'aucun point n'est placé.
  static const defaultMapCenter = LatLng(48.8566, 2.3522);

  final LocationPickerViewModel viewModel;
  final TextEditingController addressController;
  final TextEditingController latitudeController;
  final TextEditingController longitudeController;
  final String addressLabel;
  final String latitudeLabel;
  final String longitudeLabel;
  final FormFieldValidator<String> latitudeValidator;
  final FormFieldValidator<String> longitudeValidator;
  final FormFieldValidator<String>? addressValidator;
  final bool enabled;
  final AutovalidateMode? autovalidateMode;

  /// Centre de la carte quand aucun point n'est encore placé.
  final LatLng fallbackCenter;

  /// Fond de la carte ; remplaçable dans les tests.
  final Widget mapBackground;

  @override
  State<QuestLocationPicker> createState() => _QuestLocationPickerState();
}

class _QuestLocationPickerState extends State<QuestLocationPicker> {
  static const _mapHeight = 200.0;
  static const _emptyMapZoom = 12.0;
  static const _placedPointZoom = 16.0;
  static const _markerSize = 40.0;

  final MapController _mapController = MapController();
  bool _isMapReady = false;
  LatLng? _placedPoint;

  @override
  void initState() {
    super.initState();
    _placedPoint = _readPlacedPoint();
    _listenToCoordinates(widget);
  }

  @override
  void didUpdateWidget(QuestLocationPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitudeController != widget.latitudeController ||
        oldWidget.longitudeController != widget.longitudeController) {
      _stopListeningToCoordinates(oldWidget);
      _listenToCoordinates(widget);
      _onCoordinatesChanged();
    }
  }

  @override
  void dispose() {
    _stopListeningToCoordinates(widget);
    _mapController.dispose();
    super.dispose();
  }

  void _listenToCoordinates(QuestLocationPicker picker) {
    picker.latitudeController.addListener(_onCoordinatesChanged);
    picker.longitudeController.addListener(_onCoordinatesChanged);
  }

  void _stopListeningToCoordinates(QuestLocationPicker picker) {
    picker.latitudeController.removeListener(_onCoordinatesChanged);
    picker.longitudeController.removeListener(_onCoordinatesChanged);
  }

  /// Point décrit par les champs, ou `null` s'ils ne sont pas valides.
  LatLng? _readPlacedPoint() {
    final latitude = Coordinates.parse(widget.latitudeController.text);
    final longitude = Coordinates.parse(widget.longitudeController.text);
    if (latitude == null ||
        longitude == null ||
        !Coordinates.isValidLatitude(latitude) ||
        !Coordinates.isValidLongitude(longitude)) {
      return null;
    }
    return LatLng(latitude, longitude);
  }

  void _onCoordinatesChanged() {
    final placedPoint = _readPlacedPoint();
    if (placedPoint == _placedPoint) return;
    setState(() => _placedPoint = placedPoint);
    if (placedPoint != null && _isMapReady) {
      final currentZoom = _mapController.camera.zoom;
      _mapController.move(
        placedPoint,
        currentZoom < _placedPointZoom ? _placedPointZoom : currentZoom,
      );
    }
  }

  void _onMapReady() {
    _isMapReady = true;
    final placedPoint = _placedPoint;
    if (placedPoint != null) _mapController.move(placedPoint, _placedPointZoom);
  }

  void _writeCoordinates(double latitude, double longitude) {
    widget.latitudeController.text = Coordinates.format(latitude);
    widget.longitudeController.text = Coordinates.format(longitude);
  }

  void _onMapTapped(LatLng tappedPoint) {
    if (!widget.enabled) return;
    widget.viewModel.onLocationEditedManually();
    _writeCoordinates(tappedPoint.latitude, tappedPoint.longitude);
  }

  void _onSuggestionSelected(AddressSuggestion suggestion) {
    FocusScope.of(context).unfocus();
    widget.addressController.text = suggestion.label;
    _writeCoordinates(suggestion.latitude, suggestion.longitude);
    widget.viewModel.onSuggestionSelected();
  }

  Future<void> _onUseMyLocationPressed() async {
    final location = await widget.viewModel.locateUser();
    if (!mounted || location == null) return;
    _writeCoordinates(location.latitude, location.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placedPoint = _placedPoint;
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final viewModel = widget.viewModel;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: widget.addressController,
              enabled: widget.enabled,
              autovalidateMode: widget.autovalidateMode,
              decoration: InputDecoration(
                labelText: widget.addressLabel,
                hintText: AppStrings.addressSearchHint,
                suffixIcon: viewModel.isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
              ),
              onChanged: viewModel.onAddressQueryChanged,
              validator: widget.addressValidator,
            ),
            if (viewModel.suggestions.isNotEmpty)
              _AddressSuggestionList(
                suggestions: viewModel.suggestions,
                onSelected: _onSuggestionSelected,
              )
            else if (viewModel.searchError != null)
              _PickerMessage(
                message: viewModel.searchError!,
                color: theme.colorScheme.error,
              )
            else if (viewModel.hasNoSearchResult)
              _PickerMessage(
                message: AppStrings.addressSearchNoResult,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            const SizedBox(height: 12),
            Text(
              AppStrings.locationPickerMapHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Semantics(
              label: AppStrings.locationPickerMapLabel,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: _mapHeight,
                  child: Stack(
                    children: [
                      FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: placedPoint ?? widget.fallbackCenter,
                          initialZoom: placedPoint == null
                              ? _emptyMapZoom
                              : _placedPointZoom,
                          onMapReady: _onMapReady,
                          onTap: (_, tappedPoint) => _onMapTapped(tappedPoint),
                          interactionOptions: const InteractionOptions(
                            flags:
                                InteractiveFlag.all & ~InteractiveFlag.rotate,
                          ),
                        ),
                        children: [
                          widget.mapBackground,
                          if (placedPoint != null)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: placedPoint,
                                  width: _markerSize,
                                  height: _markerSize,
                                  alignment: Alignment.topCenter,
                                  child: Icon(
                                    Icons.location_on,
                                    size: _markerSize,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const Positioned(
                        left: 4,
                        bottom: 4,
                        child: MapAttribution(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: !widget.enabled || viewModel.isLocating
                    ? null
                    : _onUseMyLocationPressed,
                icon: viewModel.isLocating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: const Text(AppStrings.locationPickerUseMyLocation),
              ),
            ),
            if (viewModel.locationMessage != null)
              _PickerMessage(
                message: viewModel.locationMessage!,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: widget.latitudeController,
                    enabled: widget.enabled,
                    autovalidateMode: widget.autovalidateMode,
                    decoration: InputDecoration(
                      labelText: widget.latitudeLabel,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onChanged: (_) => viewModel.onLocationEditedManually(),
                    validator: widget.latitudeValidator,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: widget.longitudeController,
                    enabled: widget.enabled,
                    autovalidateMode: widget.autovalidateMode,
                    decoration: InputDecoration(
                      labelText: widget.longitudeLabel,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    onChanged: (_) => viewModel.onLocationEditedManually(),
                    validator: widget.longitudeValidator,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _AddressSuggestionList extends StatelessWidget {
  const _AddressSuggestionList({
    required this.suggestions,
    required this.onSelected,
  });

  final List<AddressSuggestion> suggestions;
  final ValueChanged<AddressSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 4),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final suggestion in suggestions)
            ListTile(
              dense: true,
              leading: const Icon(Icons.place_outlined),
              title: Text(suggestion.label),
              onTap: () => onSelected(suggestion),
            ),
        ],
      ),
    );
  }
}

class _PickerMessage extends StatelessWidget {
  const _PickerMessage({required this.message, required this.color});

  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }
}
