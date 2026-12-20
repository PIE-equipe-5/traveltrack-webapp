import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/coordinates.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/services/quest_service.dart';
import 'package:traveltrack/src/viewmodels/add_quest_viewmodel.dart';
import 'package:traveltrack/src/widgets/quest_location_picker.dart';
import 'package:traveltrack/src/widgets/vector_map_background.dart';

class AddQuestScreen extends StatefulWidget {
  const AddQuestScreen({
    super.key,
    this.createQuest,
    this.createLocationPicker,
    this.mapBackground = const VectorMapBackground(),
  });

  final Future<void> Function(NewQuest)? createQuest;

  /// Crée l'état de chaque sélecteur de lieu ; remplaçable dans les tests.
  final LocationPickerFactory? createLocationPicker;

  /// Fond des cartes de sélection ; remplaçable dans les tests.
  final Widget mapBackground;

  @override
  State<AddQuestScreen> createState() => _AddQuestScreenState();
}

class _AddQuestScreenState extends State<AddQuestScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AddQuestViewModel _viewModel = AddQuestViewModel(
    createLocationPicker: widget.createLocationPicker,
  );
  final _stepLocationControllers =
      <QuestStepDraft, _StepLocationControllers>{};
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _xp = TextEditingController(text: '0');
  final _imageUrl = TextEditingController();
  final _address = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _radius = TextEditingController(text: '100');
  QuestCategory _category = QuestCategory.histoire;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewModel.addListener(_clearError);
    _viewModel.addListener(_releaseRemovedStepControllers);
  }

  @override
  void dispose() {
    _viewModel.removeListener(_clearError);
    _viewModel.removeListener(_releaseRemovedStepControllers);
    _viewModel.dispose();
    for (final controllers in _stepLocationControllers.values) {
      controllers.dispose();
    }
    for (final controller in [
      _title,
      _description,
      _xp,
      _imageUrl,
      _address,
      _latitude,
      _longitude,
      _radius,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  _StepLocationControllers _controllersFor(QuestStepDraft step) =>
      _stepLocationControllers.putIfAbsent(
        step,
        () => _StepLocationControllers(step),
      );

  /// Libère les champs des étapes supprimées, une fois leurs widgets retirés.
  void _releaseRemovedStepControllers() {
    final removedSteps = _stepLocationControllers.keys
        .where((step) => !_viewModel.steps.contains(step))
        .toList();
    for (final step in removedSteps) {
      final controllers = _stepLocationControllers.remove(step)!;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controllers.dispose(),
      );
    }
  }

  /// Point de départ de la quête, pour centrer les cartes des étapes.
  LatLng _questCenterOrDefault() {
    final latitude = Coordinates.parse(_latitude.text);
    final longitude = Coordinates.parse(_longitude.text);
    if (latitude == null ||
        longitude == null ||
        !Coordinates.isValidLatitude(latitude) ||
        !Coordinates.isValidLongitude(longitude)) {
      return QuestLocationPicker.defaultMapCenter;
    }
    return LatLng(latitude, longitude);
  }

  String? _required(String? value) => value == null || value.trim().isEmpty
      ? AppStrings.questFormRequired
      : null;

  String? _coordinate(String? value, double min, double max) {
    final number = Coordinates.parse(value ?? '');
    if (number == null || number < min || number > max) {
      return AppStrings.questFormCoordinateRange(min, max);
    }
    return null;
  }

  String? _latitudeValidator(String? value) => _coordinate(
    value,
    Coordinates.minimumLatitude,
    Coordinates.maximumLatitude,
  );

  String? _longitudeValidator(String? value) => _coordinate(
    value,
    Coordinates.minimumLongitude,
    Coordinates.maximumLongitude,
  );

  String? _integer(String? value, {required int min}) {
    final number = int.tryParse((value ?? '').trim());
    if (number == null || number < min || number > 2147483647) {
      return AppStrings.questFormIntegerRange(min);
    }
    return null;
  }

  String? _validateImageUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return AppStrings.questFormInvalidImageUrl;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final description = _description.text.trim();
    final imageUrl = _imageUrl.text.trim();
    final quest = NewQuest(
      title: _title.text.trim(),
      category: _category,
      description: description.isEmpty ? null : description,
      xp: int.parse(_xp.text.trim()),
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
      startAddress: _address.text.trim(),
      lat: Coordinates.parse(_latitude.text)!,
      lng: Coordinates.parse(_longitude.text)!,
      validationRadiusMeters: int.parse(_radius.text.trim()),
      steps: _viewModel.steps.map((step) => step.toQuestStep()).toList(),
    );
    try {
      await (widget.createQuest ?? QuestService.createQuest)(quest);
    } catch (error, stackTrace) {
      developer.log(
        'Impossible de créer la quête',
        name: 'AddQuestScreen',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = AppStrings.questFormSaveError;
        });
      }
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.questFormSaved)));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/quests');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.addQuestScreenTitle)),
        body: Form(
          key: _formKey,
          onChanged: _clearError,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _title,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormTitle,
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<QuestCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormCategory,
                  ),
                  items: QuestCategory.values
                      .where((category) => category != QuestCategory.all)
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category.label),
                        ),
                      )
                      .toList(),
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _category = value);
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _description,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormDescription,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _xp,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormExperience,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) => _integer(value, min: 0),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _imageUrl,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormImageUrl,
                  ),
                  keyboardType: TextInputType.url,
                  validator: _validateImageUrl,
                ),
                const SizedBox(height: 16),
                Text(
                  AppStrings.questFormLocationHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                QuestLocationPicker(
                  viewModel: _viewModel.questLocationPicker,
                  addressController: _address,
                  latitudeController: _latitude,
                  longitudeController: _longitude,
                  addressLabel: AppStrings.questFormAddress,
                  addressValidator: _required,
                  latitudeLabel: AppStrings.questFormLatitude,
                  longitudeLabel: AppStrings.questFormLongitude,
                  latitudeValidator: _latitudeValidator,
                  longitudeValidator: _longitudeValidator,
                  enabled: !_isSaving,
                  mapBackground: widget.mapBackground,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _radius,
                  decoration: const InputDecoration(
                    labelText: AppStrings.questFormRadius,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) => _integer(value, min: 1),
                ),
                const SizedBox(height: 24),
                Text(
                  AppStrings.questStepsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, child) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, step) in _viewModel.steps.indexed)
                        Column(
                          key: ObjectKey(step),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppStrings.questStepNumber(index + 1),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                ),
                                IconButton(
                                  tooltip: AppStrings.questStepRemove(
                                    index + 1,
                                  ),
                                  onPressed: _isSaving
                                      ? null
                                      : () => _viewModel.removeStep(step),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                            TextFormField(
                              initialValue: step.title,
                              enabled: !_isSaving,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: const InputDecoration(
                                labelText: AppStrings.questStepTitle,
                              ),
                              onChanged: (value) => step.title = value,
                              validator: _required,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              initialValue: step.description,
                              enabled: !_isSaving,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: const InputDecoration(
                                labelText: AppStrings.questStepDescription,
                              ),
                              maxLines: 3,
                              onChanged: (value) => step.description = value,
                              validator: _required,
                            ),
                            const SizedBox(height: 16),
                            QuestLocationPicker(
                              viewModel: step.locationPicker,
                              addressController:
                                  _controllersFor(step).placeSearch,
                              latitudeController: _controllersFor(
                                step,
                              ).latitude,
                              longitudeController: _controllersFor(
                                step,
                              ).longitude,
                              addressLabel: AppStrings.questStepPlaceSearch,
                              latitudeLabel: AppStrings.questStepLatitude,
                              longitudeLabel: AppStrings.questStepLongitude,
                              latitudeValidator: _latitudeValidator,
                              longitudeValidator: _longitudeValidator,
                              enabled: !_isSaving,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              fallbackCenter: _questCenterOrDefault(),
                              mapBackground: widget.mapBackground,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              initialValue: step.radius,
                              enabled: !_isSaving,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: const InputDecoration(
                                labelText: AppStrings.questStepRadius,
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (value) => step.radius = value,
                              validator: (value) => _integer(value, min: 1),
                            ),
                          ],
                        ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _isSaving || !_viewModel.canAddStep
                            ? null
                            : _viewModel.addStep,
                        icon: const Icon(Icons.add),
                        label: const Text(AppStrings.questStepAdd),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton(
                  onPressed: _isSaving ? null : _submit,
                  child: Text(
                    _isSaving
                        ? AppStrings.questFormSaving
                        : AppStrings.questFormSubmit,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Champs de lieu d'une étape. Les coordonnées saisies sont recopiées dans
/// le brouillon de l'étape à chaque modification.
class _StepLocationControllers {
  _StepLocationControllers(QuestStepDraft step)
    : latitude = TextEditingController(text: step.latitude),
      longitude = TextEditingController(text: step.longitude) {
    latitude.addListener(() => step.latitude = latitude.text);
    longitude.addListener(() => step.longitude = longitude.text);
  }

  /// Recherche de lieu : aide à placer le point, non enregistrée.
  final TextEditingController placeSearch = TextEditingController();
  final TextEditingController latitude;
  final TextEditingController longitude;

  void dispose() {
    placeSearch.dispose();
    latitude.dispose();
    longitude.dispose();
  }
}
