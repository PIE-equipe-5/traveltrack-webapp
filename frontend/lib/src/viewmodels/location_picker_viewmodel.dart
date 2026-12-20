import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/address_suggestion.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/geocoding_service.dart';
import 'package:traveltrack/src/viewmodels/map_location_viewmodel.dart';

typedef AddressSearch = Future<List<AddressSuggestion>> Function(String query);
typedef CurrentLocationRequest = Future<UserLocation?> Function();

/// État du choix d'un lieu dans le formulaire de quête : suggestions
/// d'adresses pendant la saisie et position actuelle de l'utilisateur.
/// Une instance par lieu (la quête, puis chaque étape).
class LocationPickerViewModel extends ChangeNotifier {
  LocationPickerViewModel({
    AddressSearch? searchAddresses,
    CurrentLocationRequest? requestCurrentLocation,
    this.searchDelay = const Duration(milliseconds: 300),
  }) {
    if (searchAddresses != null) {
      _searchAddresses = searchAddresses;
    } else {
      final geocodingService = GeocodingService();
      _ownedGeocodingService = geocodingService;
      _searchAddresses = geocodingService.searchAddresses;
    }
    if (requestCurrentLocation != null) {
      _requestCurrentLocation = requestCurrentLocation;
    } else {
      final locationViewModel = MapLocationViewModel();
      _ownedLocationViewModel = locationViewModel;
      _requestCurrentLocation = locationViewModel.requestCurrentLocation;
    }
  }

  /// Précision au-delà de laquelle on prévient que la position est
  /// approximative (souvent le cas sur ordinateur, sans GPS).
  static const approximateLocationThresholdInMeters = 50.0;

  /// Attente après la dernière frappe avant de lancer la recherche, pour ne
  /// pas envoyer une requête par lettre.
  final Duration searchDelay;

  late final AddressSearch _searchAddresses;
  late final CurrentLocationRequest _requestCurrentLocation;
  GeocodingService? _ownedGeocodingService;
  MapLocationViewModel? _ownedLocationViewModel;
  Timer? _searchDelayTimer;
  int _searchRequestNumber = 0;
  bool _isDisposed = false;

  List<AddressSuggestion> _suggestions = const [];
  List<AddressSuggestion> get suggestions => _suggestions;

  bool _isSearching = false;
  bool get isSearching => _isSearching;

  String? _searchError;
  String? get searchError => _searchError;

  bool _hasNoSearchResult = false;

  /// La dernière recherche a abouti mais n'a rien trouvé.
  bool get hasNoSearchResult => _hasNoSearchResult;

  bool _isLocating = false;
  bool get isLocating => _isLocating;

  String? _locationMessage;

  /// Erreur ou avertissement (position approximative) après « Ma position ».
  String? get locationMessage => _locationMessage;

  /// À appeler à chaque modification du champ d'adresse par l'utilisateur.
  void onAddressQueryChanged(String query) {
    _searchDelayTimer?.cancel();
    _searchRequestNumber++;
    _searchError = null;
    _hasNoSearchResult = false;
    _isSearching = false;
    if (query.trim().length < GeocodingService.minimumQueryLength) {
      _suggestions = const [];
      _notifyIfActive();
      return;
    }
    _notifyIfActive();
    _searchDelayTimer = Timer(searchDelay, () => unawaited(_search(query)));
  }

  /// Une suggestion a été choisie : on masque la liste.
  void onSuggestionSelected() {
    _searchDelayTimer?.cancel();
    _searchRequestNumber++;
    _suggestions = const [];
    _isSearching = false;
    _searchError = null;
    _hasNoSearchResult = false;
    _locationMessage = null;
    _notifyIfActive();
  }

  /// Le lieu a été placé à la main (carte ou coordonnées) : l'ancien message
  /// de position n'est plus d'actualité.
  void onLocationEditedManually() {
    if (_locationMessage == null) return;
    _locationMessage = null;
    _notifyIfActive();
  }

  Future<void> _search(String query) async {
    final requestNumber = _searchRequestNumber;
    _isSearching = true;
    _notifyIfActive();
    try {
      final results = await _searchAddresses(query);
      if (_isDisposed || requestNumber != _searchRequestNumber) return;
      _suggestions = List.unmodifiable(results);
      _hasNoSearchResult = results.isEmpty;
    } catch (error, stackTrace) {
      developer.log(
        'Recherche d’adresse impossible',
        name: 'LocationPickerViewModel',
        error: error,
        stackTrace: stackTrace,
      );
      if (_isDisposed || requestNumber != _searchRequestNumber) return;
      _suggestions = const [];
      _searchError = AppStrings.addressSearchError;
    }
    _isSearching = false;
    _notifyIfActive();
  }

  /// Demande la position actuelle (autorisation comprise). Renvoie `null` si
  /// elle est indisponible ; [locationMessage] explique alors pourquoi.
  Future<UserLocation?> locateUser() async {
    if (_isLocating) return null;
    _isLocating = true;
    _locationMessage = null;
    _notifyIfActive();
    UserLocation? location;
    try {
      location = await _requestCurrentLocation();
    } catch (error, stackTrace) {
      developer.log(
        'Position actuelle indisponible',
        name: 'LocationPickerViewModel',
        error: error,
        stackTrace: stackTrace,
      );
    }
    if (_isDisposed) return null;
    _isLocating = false;
    if (location == null) {
      _locationMessage = AppStrings.locationPickerUnavailable;
    } else if (location.accuracyInMeters >
        approximateLocationThresholdInMeters) {
      _locationMessage = AppStrings.locationPickerApproximate(
        location.accuracyInMeters,
      );
    }
    _notifyIfActive();
    return location;
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchDelayTimer?.cancel();
    _ownedGeocodingService?.dispose();
    _ownedLocationViewModel?.dispose();
    super.dispose();
  }
}
