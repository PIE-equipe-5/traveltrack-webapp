// path: lib/src/views/map_screen.dart
import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/constants/app_colors.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/constants/location_strings.dart';
import 'package:traveltrack/src/models/map_rotation.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/services/quest_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/quest_journey_viewmodel.dart';
import 'package:traveltrack/src/widgets/active_quest_panel.dart';
import 'package:traveltrack/src/widgets/nearby_quest_panel.dart';
import 'package:traveltrack/src/widgets/quest_image.dart';
import 'package:traveltrack/src/widgets/quest_step_badge.dart';
import 'package:url_launcher/url_launcher.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, this.locationViewModel});

  final MapLocationViewModel? locationViewModel;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with SingleTickerProviderStateMixin {
  // Centre affiché tant que la position de l'utilisateur est inconnue.
  static const _defaultMapCenter = LatLng(48.8566, 2.3522); // Paris
  static const _proximityCircleRadiusInMeters = 80.0;
  static const _minimumMapZoom = 5.5;
  static const _userRecenterZoom = 16.0;
  static const _questStartZoom = 16.0;
  static const _expandedSheetControlsBottom = 214.0;
  static const _northResetAnimationDuration = Duration(milliseconds: 300);

  late final AnimationController _northResetAnimationController =
      AnimationController(vsync: this, duration: _northResetAnimationDuration)
        ..addListener(_applyNorthResetAnimationStep);
  Animation<double>? _northResetRotationInDegrees;

  List<Quest> _quests = [];
  int _questLoadVersion = 0;
  String? _error;
  String _searchQuery = '';
  QuestCategory? _selectedCategory; // null = "Toutes"
  bool _isNearbySheetDismissed = false;
  String? _selectedNearbyQuestId;
  double _nearbyDragDistance = 0;
  double _nearbySlideDirection = 1;
  bool _isActiveQuestPanelExpanded = true;
  int _activeQuestPanelStartRevision = -1;

  final MapController _mapController = MapController();
  late MapLocationViewModel _locationViewModel;
  StreamSubscription<MapRecenterRequest>? _recenterRequestSubscription;
  bool _isMapReady = false;
  MapRecenterRequest? _recenterRequestWaitingForMap;
  Quest? _nearbyQuestWaitingForMap;
  int _handledJourneyStartRevision = -1;

  @override
  void initState() {
    super.initState();
    _activeQuestPanelStartRevision = questJourneyViewModel.startRevision;
    _initializeLocation();
    questJourneyViewModel.addListener(_onJourneyChanged);
    QuestService.changes.addListener(_loadQuests);
    _loadQuests();
  }

  void _initializeLocation() {
    _locationViewModel = widget.locationViewModel ?? MapLocationViewModel();
    _locationViewModel.addListener(_onUserLocationStateChanged);
    _recenterRequestSubscription = _locationViewModel.recenterRequests.listen(
      _applyRecenterRequest,
    );
    _locationViewModel.startTrackingIfAlreadyAllowed();
  }

  @override
  void didUpdateWidget(MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locationViewModel != widget.locationViewModel) {
      _recenterRequestSubscription?.cancel();
      _locationViewModel.removeListener(_onUserLocationStateChanged);
      if (oldWidget.locationViewModel == null) _locationViewModel.dispose();
      _recenterRequestWaitingForMap = null;
      _initializeLocation();
    }
  }

  @override
  void dispose() {
    QuestService.changes.removeListener(_loadQuests);
    questJourneyViewModel.removeListener(_onJourneyChanged);
    _recenterRequestSubscription?.cancel();
    _locationViewModel.removeListener(_onUserLocationStateChanged);
    if (widget.locationViewModel == null) _locationViewModel.dispose();
    _northResetAnimationController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onUserLocationStateChanged() {
    if (mounted) setState(() {});
  }

  void _onJourneyChanged() {
    if (!mounted) return;
    _centerOnStartedQuest();
    setState(() {
      if (questJourneyViewModel.activeProgress != null &&
          _activeQuestPanelStartRevision !=
              questJourneyViewModel.startRevision) {
        _activeQuestPanelStartRevision = questJourneyViewModel.startRevision;
        _isActiveQuestPanelExpanded = true;
      }
    });
  }

  void _onMapReady() {
    _isMapReady = true;
    final waitingRecenterRequest = _recenterRequestWaitingForMap;
    _recenterRequestWaitingForMap = null;
    if (waitingRecenterRequest != null) {
      _applyRecenterRequest(waitingRecenterRequest);
    }
    final waitingNearbyQuest = _nearbyQuestWaitingForMap;
    _nearbyQuestWaitingForMap = null;
    if (waitingNearbyQuest != null &&
        questJourneyViewModel.activeProgress == null &&
        _selectedNearbyQuestId == waitingNearbyQuest.id) {
      _focusNearbyQuest(waitingNearbyQuest);
    }
    _centerOnStartedQuest();
  }

  void _focusNearbyQuest(Quest quest) {
    _locationViewModel.onMapMovedByUser();
    if (!_isMapReady) {
      _nearbyQuestWaitingForMap = quest;
      return;
    }
    final zoom = _mapController.camera.zoom;
    _mapController.move(
      LatLng(quest.lat, quest.lng),
      zoom < _questStartZoom ? _questStartZoom : zoom,
    );
  }

  void _centerOnStartedQuest() {
    final progress = questJourneyViewModel.activeProgress;
    final startRevision = questJourneyViewModel.startRevision;
    if (!_isMapReady ||
        progress == null ||
        startRevision == _handledJourneyStartRevision) {
      return;
    }
    _handledJourneyStartRevision = startRevision;
    final firstStep = progress.steps.isEmpty ? null : progress.steps.first;
    _locationViewModel.onMapMovedByUser();
    _mapController.move(
      firstStep == null
          ? LatLng(progress.quest.lat, progress.quest.lng)
          : LatLng(firstStep.latitude, firstStep.longitude),
      _questStartZoom,
    );
  }

  void _applyRecenterRequest(MapRecenterRequest recenterRequest) {
    if (!_locationViewModel.isFollowingUser) return;
    if (!_isMapReady) {
      _recenterRequestWaitingForMap = recenterRequest;
      return;
    }
    final currentZoom = _mapController.camera.zoom;
    final targetZoom =
        recenterRequest.isRequestedByUser && currentZoom < _userRecenterZoom
        ? _userRecenterZoom
        : currentZoom;
    _mapController.move(
      LatLng(
        recenterRequest.location.latitude,
        recenterRequest.location.longitude,
      ),
      targetZoom,
    );
  }

  /// Bouton boussole : tourne la carte en douceur pour remettre le nord en
  /// haut, sans changer ni le centre ni le zoom.
  void _resetMapToNorth() {
    if (!_isMapReady) return;
    final currentRotation = _mapController.camera.rotation;
    final targetRotation = northUpRotationTarget(currentRotation);
    if (currentRotation == targetRotation) return;

    _northResetRotationInDegrees =
        Tween<double>(begin: currentRotation, end: targetRotation).animate(
          CurvedAnimation(
            parent: _northResetAnimationController,
            curve: Curves.easeOut,
          ),
        );
    _northResetAnimationController.forward(from: 0);
  }

  void _applyNorthResetAnimationStep() {
    final northResetRotation = _northResetRotationInDegrees;
    if (northResetRotation == null) return;
    _mapController.rotate(northResetRotation.value);
  }

  LatLng? get _userLatLng {
    final userLocation = _locationViewModel.currentLocation;
    if (userLocation == null) return null;
    return LatLng(userLocation.latitude, userLocation.longitude);
  }

  IconData get _locationButtonIcon {
    return _locationViewModel.hasLocationError
        ? Icons.location_disabled
        : Icons.my_location;
  }

  Future<void> _loadQuests() async {
    final version = ++_questLoadVersion;
    try {
      final quests = await QuestService.fetchQuests();
      if (!mounted || version != _questLoadVersion) return;
      setState(() {
        _quests = quests;
        if (!quests.any((quest) => quest.id == _selectedNearbyQuestId)) {
          _selectedNearbyQuestId = null;
        }
        _error = null;
      });
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de charger les quêtes',
        name: 'MapScreen',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted && version == _questLoadVersion) {
        setState(() => _error = AppStrings.mapQuestsLoadError);
      }
    }
  }

  // Quests are fetched from Supabase without a distance (that depends on
  // where the user is standing), so it's computed live against the current
  // position instead of being read off the model.
  double _distanceKm(Quest quest) {
    final distanceOrigin = _userLatLng ?? _defaultMapCenter;
    final meters = Geolocator.distanceBetween(
      distanceOrigin.latitude,
      distanceOrigin.longitude,
      quest.lat,
      quest.lng,
    );
    return meters / 1000;
  }

  List<Quest> get _filteredQuests {
    final query = _searchQuery.trim().toLowerCase();
    return _quests.where((quest) {
      final matchesCategory =
          _selectedCategory == null || quest.category == _selectedCategory;
      final matchesSearch =
          query.isEmpty ||
          quest.title.toLowerCase().contains(query) ||
          quest.startAddress.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<Quest> get _nearbyQuests {
    final quests = _filteredQuests;
    quests.sort((first, second) {
      final distanceOrder = _distanceKm(first).compareTo(_distanceKm(second));
      return distanceOrder != 0 ? distanceOrder : first.id.compareTo(second.id);
    });
    return quests;
  }

  void _selectNearbyQuest(List<Quest> quests, int index) {
    if (index < 0 || index >= quests.length) return;
    final quest = quests[index];
    if (_selectedNearbyQuestId == quest.id) return;
    final selectedIndex = quests.indexWhere(
      (candidate) => candidate.id == _selectedNearbyQuestId,
    );
    setState(() {
      _nearbySlideDirection = index > (selectedIndex < 0 ? 0 : selectedIndex)
          ? 1
          : -1;
      _selectedNearbyQuestId = quest.id;
    });
    _focusNearbyQuest(quest);
  }

  @override
  Widget build(BuildContext context) {
    final progress = questJourneyViewModel.activeProgress;
    final activeQuestStartRevision = questJourneyViewModel.startRevision;
    final quests = progress == null ? _filteredQuests : [progress.quest];
    final userLatLng = _userLatLng;
    final nearbyQuests = progress != null || userLatLng == null
        ? <Quest>[]
        : _nearbyQuests;
    final selectedIndex = nearbyQuests.indexWhere(
      (quest) => quest.id == _selectedNearbyQuestId,
    );
    final nearbyIndex = selectedIndex < 0 ? 0 : selectedIndex;
    final nearbyQuest = nearbyQuests.isEmpty ? null : nearbyQuests[nearbyIndex];
    final isNearbySheetExpanded =
        nearbyQuest != null && !_isNearbySheetDismissed;
    final isFollowingUser =
        _locationViewModel.isFollowingUser &&
        _locationViewModel.status == UserLocationStatus.tracking;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // --- Carte ---
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _defaultMapCenter,
                  initialZoom: 14,
                  minZoom: _minimumMapZoom,
                  onMapReady: _onMapReady,
                  onPositionChanged: (camera, hasGesture) {
                    if (!hasGesture) return;
                    // L'utilisateur reprend la main : on n'impose plus le nord.
                    _northResetAnimationController.stop();
                    _locationViewModel.onMapMovedByUser();
                  },
                ),
                children: [
                  const _MapBackground(),
                  // Cercle de proximité autour de l'utilisateur
                  if (userLatLng != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: userLatLng,
                          radius: _proximityCircleRadiusInMeters,
                          useRadiusInMeter: true,
                          color: AppColors.mapUserLocationHalo,
                          borderColor: AppColors.mapUserLocation,
                          borderStrokeWidth: 1,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      // Pins des quêtes
                      if (progress == null || progress.steps.isEmpty)
                        ...quests.map((quest) {
                          return Marker(
                            point: LatLng(quest.lat, quest.lng),
                            width: 48,
                            height: 48,
                            child: GestureDetector(
                              onTap: () => context.push('/quest/${quest.id}'),
                              child: _QuestPin(imageUrl: quest.imageUrl),
                            ),
                          );
                        }),
                      if (progress != null)
                        ...progress.steps.map(
                          (step) => Marker(
                            point: LatLng(step.latitude, step.longitude),
                            width: 38,
                            height: 38,
                            child: QuestStepBadge(step: step),
                          ),
                        ),
                      // Position utilisateur
                      if (userLatLng != null)
                        Marker(
                          point: userLatLng,
                          width: 14,
                          height: 14,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.mapUserLocation,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).colorScheme.surface,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Positioned(
              left: 8,
              top: progress != null ? 8 : null,
              bottom: progress != null
                  ? null
                  : isNearbySheetExpanded
                  ? _expandedSheetControlsBottom
                  : 8,
              child: const _MapAttribution(),
            ),

            // --- Barre de recherche + filtres ---
            if (progress == null)
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Column(
                  children: [
                    _SearchBar(
                      onChanged: (value) => setState(() {
                        _searchQuery = value;
                        _selectedNearbyQuestId = null;
                        _isNearbySheetDismissed = false;
                      }),
                    ),
                    const SizedBox(height: 10),
                    _CategoryFilters(
                      selected: _selectedCategory,
                      onSelect: (cat) => setState(() {
                        _selectedCategory = cat;
                        _selectedNearbyQuestId = null;
                        _isNearbySheetDismissed = false;
                      }),
                    ),
                    if (_locationViewModel.isErrorMessageVisible) ...[
                      const SizedBox(height: 10),
                      _LocationErrorBanner(
                        status: _locationViewModel.status,
                        onRetry: _locationViewModel.onRecenterButtonPressed,
                        onClose: _locationViewModel.dismissErrorMessage,
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Material(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Text(
                                _error!,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onErrorContainer,
                                ),
                              ),
                              TextButton(
                                onPressed: _loadQuests,
                                child: const Text(AppStrings.questRetry),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            // --- Boutons boussole + localisation (bas droite) ---
            Positioned(
              right: 12,
              top: progress != null ? 12 : null,
              bottom: progress != null
                  ? null
                  : isNearbySheetExpanded
                  ? _expandedSheetControlsBottom
                  : 20,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Seule la boussole se reconstruit quand la carte tourne.
                  StreamBuilder<MapEvent>(
                    stream: _mapController.mapEventStream,
                    builder: (context, mapEventSnapshot) => _RoundIconButton(
                      icon: Icons.navigation,
                      iconRotationInRadians:
                          mapEventSnapshot.data?.camera.rotationRad ?? 0,
                      semanticLabel: AppStrings.resetMapNorthButtonLabel,
                      onTap: _resetMapToNorth,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _RoundIconButton(
                    icon: _locationButtonIcon,
                    iconColor: isFollowingUser
                        ? Theme.of(context).colorScheme.primary
                        : null,
                    isLoading:
                        _locationViewModel.status ==
                        UserLocationStatus.locating,
                    semanticLabel: LocationStrings.recenterButtonLabel,
                    onTap: _locationViewModel.onRecenterButtonPressed,
                  ),
                ],
              ),
            ),

            // --- Sheet quête à proximité ---
            if (nearbyQuest != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 8,
                child: NearbyQuestPanel(
                  isExpanded: isNearbySheetExpanded,
                  onExpand: () =>
                      setState(() => _isNearbySheetDismissed = false),
                  onCollapse: () =>
                      setState(() => _isNearbySheetDismissed = true),
                  child: GestureDetector(
                    onHorizontalDragStart: (_) => _nearbyDragDistance = 0,
                    onHorizontalDragUpdate: (details) =>
                        _nearbyDragDistance += details.delta.dx,
                    onHorizontalDragEnd: (details) {
                      final velocity = details.primaryVelocity ?? 0;
                      if (_nearbyDragDistance < -40 || velocity < -300) {
                        _selectNearbyQuest(nearbyQuests, nearbyIndex + 1);
                      } else if (_nearbyDragDistance > 40 || velocity > 300) {
                        _selectNearbyQuest(nearbyQuests, nearbyIndex - 1);
                      }
                    },
                    child: _NearbyQuestSheet(
                      quest: nearbyQuest,
                      distanceKm: _distanceKm(nearbyQuest),
                      position: nearbyIndex,
                      count: nearbyQuests.length,
                      slideDirection: _nearbySlideDirection,
                      onPrevious: nearbyIndex > 0
                          ? () => _selectNearbyQuest(
                              nearbyQuests,
                              nearbyIndex - 1,
                            )
                          : null,
                      onNext: nearbyIndex + 1 < nearbyQuests.length
                          ? () => _selectNearbyQuest(
                              nearbyQuests,
                              nearbyIndex + 1,
                            )
                          : null,
                      onClose: () =>
                          setState(() => _isNearbySheetDismissed = true),
                    ),
                  ),
                ),
              ),
            if (progress != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 8,
                child: NearbyQuestPanel(
                  dismissKey: ValueKey(
                    'active-quest-sheet-${questJourneyViewModel.startRevision}',
                  ),
                  collapsedLabel: AppStrings.questPanelExpand,
                  isExpanded: _isActiveQuestPanelExpanded,
                  onExpand: () =>
                      setState(() => _isActiveQuestPanelExpanded = true),
                  onCollapse: () =>
                      setState(() => _isActiveQuestPanelExpanded = false),
                  child: ActiveQuestPanel(
                    progress: progress,
                    isVerifying: questJourneyViewModel.isLoading,
                    errorMessage: questJourneyViewModel.error,
                    onCollapse: () =>
                        setState(() => _isActiveQuestPanelExpanded = false),
                    onVerify: () => unawaited(
                      questJourneyViewModel.verifyCurrentLocation(
                        _locationViewModel.requestCurrentLocation,
                      ),
                    ),
                    onStop: () {
                      // N'arrête que la quête affichée quand le panneau a été
                      // construit, pas une autre lancée entre-temps.
                      if (questJourneyViewModel.startRevision ==
                          activeQuestStartRevision) {
                        questJourneyViewModel.stop();
                      }
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapAttribution extends StatelessWidget {
  const _MapAttribution();

  Future<void> _openLink(BuildContext context, String url) async {
    try {
      if (await launchUrl(Uri.parse(url))) return;
    } catch (error, stackTrace) {
      developer.log(
        "Impossible d'ouvrir l'attribution",
        name: 'MapScreen',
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

class _MapBackground extends StatefulWidget {
  const _MapBackground();

  @override
  State<_MapBackground> createState() => _MapBackgroundState();
}

class _MapBackgroundState extends State<_MapBackground> {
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
        name: 'MapScreen',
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

class _QuestPin extends StatelessWidget {
  const _QuestPin({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        shape: BoxShape.circle,
        border: Border.all(
          color: Theme.of(context).colorScheme.surface,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.26),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: QuestImage(imageUrl: imageUrl, width: 48, height: 48),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(Icons.search, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              decoration: const InputDecoration(
                hintText: AppStrings.mapSearchHint,
                border: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({required this.selected, required this.onSelect});

  final QuestCategory? selected;
  final ValueChanged<QuestCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterChip(
            label: AppStrings.mapAllCategories,
            isSelected: selected == null,
            onTap: () => onSelect(null),
          ),
          const SizedBox(width: 8),
          ...QuestCategory.values.where((cat) => cat != QuestCategory.all).map((
            cat,
          ) {
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _FilterChip(
                label: cat.label,
                isSelected: selected == cat,
                onTap: () => onSelect(cat),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.isLoading = false,
    this.semanticLabel,
    this.iconRotationInRadians = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool isLoading;
  final String? semanticLabel;

  /// Fait tourner l'icône, par exemple pour que l'aiguille de la boussole
  /// pointe toujours vers le nord de la carte.
  final double iconRotationInRadians;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: isLoading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Transform.rotate(
                  angle: iconRotationInRadians,
                  child: Icon(
                    icon,
                    color: iconColor ?? colorScheme.onSurface,
                    size: 22,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Message affiché quand la position de l'utilisateur ne peut pas être
/// obtenue, avec une action pour réessayer.
class _LocationErrorBanner extends StatelessWidget {
  const _LocationErrorBanner({
    required this.status,
    required this.onRetry,
    required this.onClose,
  });

  final UserLocationStatus status;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  String get _message {
    return switch (status) {
      UserLocationStatus.serviceUnavailable =>
        LocationStrings.locationNotSupportedMessage,
      UserLocationStatus.positionUnavailable =>
        LocationStrings.positionUnavailableMessage,
      _ => LocationStrings.permissionRequiredMessage,
    };
  }

  String? get _hint {
    return status == UserLocationStatus.permissionBlocked
        ? LocationStrings.permissionBlockedHint
        : null;
  }

  String get _actionLabel {
    return status == UserLocationStatus.permissionDismissed
        ? LocationStrings.enableLocationAction
        : LocationStrings.retryAction;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hint = _hint;

    return Material(
      color: colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.location_off_outlined,
                    size: 20,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _message,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                        if (hint != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            hint,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  color: colorScheme.onErrorContainer,
                  tooltip: LocationStrings.closeMessageTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                child: Text(_actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearbyQuestSheet extends StatelessWidget {
  const _NearbyQuestSheet({
    required this.quest,
    required this.distanceKm,
    required this.onClose,
    required this.position,
    required this.count,
    required this.slideDirection,
    required this.onPrevious,
    required this.onNext,
  });

  final Quest quest;
  final double distanceKm;
  final VoidCallback onClose;
  final int position;
  final int count;
  final double slideDirection;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  Future<void> _openDirections(BuildContext context) async {
    try {
      if (await launchUrl(
        quest.directionsUri,
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (error, stackTrace) {
      developer.log(
        "Impossible d'ouvrir l'itinéraire",
        name: 'MapScreen',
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
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          QuestPanelDragHandle(
            onTap: onClose,
            label: AppStrings.nearbyQuestPanelCollapse,
          ),
          Row(
            children: [
              const SizedBox(width: 16),
              Icon(
                Icons.location_on,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  AppStrings.nearbyQuestPanel,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (count > 1) ...[
                IconButton(
                  onPressed: onPrevious,
                  tooltip: AppStrings.nearbyQuestPrevious,
                  icon: const Icon(Icons.chevron_left),
                  visualDensity: VisualDensity.compact,
                ),
                Text(AppStrings.nearbyQuestPosition(position + 1, count)),
                IconButton(
                  onPressed: onNext,
                  tooltip: AppStrings.nearbyQuestNext,
                  icon: const Icon(Icons.chevron_right),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const SizedBox(width: 16),
              Expanded(
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key == ValueKey(quest.id);
                      return SlideTransition(
                        position: Tween<Offset>(
                          begin: Offset(
                            isIncoming ? slideDirection : -slideDirection,
                            0,
                          ),
                          end: Offset.zero,
                        ).animate(animation),
                        child: IgnorePointer(
                          ignoring: !isIncoming,
                          child: ExcludeSemantics(
                            excluding: !isIncoming,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: Row(
                      key: ValueKey(quest.id),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: QuestImage(
                            imageUrl: quest.imageUrl,
                            width: 56,
                            height: 56,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  quest.category.label,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                quest.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                AppStrings.nearbyQuestSummary(
                                  distanceKm * 1000,
                                  quest.xp,
                                ),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: onClose,
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    height: 44,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      onPressed: () => context.push('/quest/${quest.id}'),
                      child: const Text(AppStrings.nearbyQuestStart),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: IconButton(
                  icon: const Icon(Icons.directions, size: 20),
                  tooltip: AppStrings.nearbyQuestDirections,
                  onPressed: () => unawaited(_openDirections(context)),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
