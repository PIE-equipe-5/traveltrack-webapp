import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/address_suggestion.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/viewmodels/location_picker_viewmodel.dart';

const _rivoli = AddressSuggestion(
  label: '8 Rue de Rivoli 75004 Paris',
  latitude: 48.855372,
  longitude: 2.360909,
);

LocationPickerViewModel _viewModel({
  AddressSearch? searchAddresses,
  CurrentLocationRequest? requestCurrentLocation,
}) => LocationPickerViewModel(
  searchAddresses: searchAddresses ?? (_) async => const [_rivoli],
  requestCurrentLocation: requestCurrentLocation ?? () async => null,
  searchDelay: const Duration(milliseconds: 10),
);

Future<void> _waitForSearch() =>
    Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  test('ne cherche qu’après la dernière frappe, à partir de 3 lettres', () async {
    final queries = <String>[];
    final viewModel = _viewModel(
      searchAddresses: (query) async {
        queries.add(query);
        return const [_rivoli];
      },
    );
    addTearDown(viewModel.dispose);

    viewModel.onAddressQueryChanged('ri');
    await _waitForSearch();
    expect(queries, isEmpty);

    viewModel.onAddressQueryChanged('riv');
    viewModel.onAddressQueryChanged('rivo');
    viewModel.onAddressQueryChanged('rivoli');
    await _waitForSearch();

    expect(queries, ['rivoli']);
    expect(viewModel.suggestions, [_rivoli]);
    expect(viewModel.isSearching, isFalse);
  });

  test('ignore une réponse arrivée après une nouvelle saisie', () async {
    final slowResponse = Completer<List<AddressSuggestion>>();
    final viewModel = _viewModel(
      searchAddresses: (query) =>
          query == 'ancienne' ? slowResponse.future : Future.value(const []),
    );
    addTearDown(viewModel.dispose);

    viewModel.onAddressQueryChanged('ancienne');
    await _waitForSearch();
    expect(viewModel.isSearching, isTrue);
    viewModel.onAddressQueryChanged('nouvelle');
    await _waitForSearch();
    slowResponse.complete(const [_rivoli]);
    await _waitForSearch();

    expect(viewModel.suggestions, isEmpty);
    expect(viewModel.hasNoSearchResult, isTrue);
  });

  test('affiche une erreur si la recherche échoue', () async {
    final viewModel = _viewModel(
      searchAddresses: (_) async => throw Exception('hors ligne'),
    );
    addTearDown(viewModel.dispose);

    viewModel.onAddressQueryChanged('rivoli');
    await _waitForSearch();

    expect(viewModel.searchError, AppStrings.addressSearchError);
    expect(viewModel.suggestions, isEmpty);

    viewModel.onAddressQueryChanged('rivol');
    expect(viewModel.searchError, isNull);
  });

  test('masque les suggestions une fois l’une d’elles choisie', () async {
    final viewModel = _viewModel();
    addTearDown(viewModel.dispose);
    viewModel.onAddressQueryChanged('rivoli');
    await _waitForSearch();
    expect(viewModel.suggestions, isNotEmpty);

    viewModel.onSuggestionSelected();

    expect(viewModel.suggestions, isEmpty);
  });

  test('prévient si la position est approximative ou indisponible', () async {
    var nextLocation = const UserLocation(
      latitude: 48.86,
      longitude: 2.35,
      accuracyInMeters: 900,
    );
    UserLocation? locationToReturn = nextLocation;
    final viewModel = _viewModel(
      requestCurrentLocation: () async => locationToReturn,
    );
    addTearDown(viewModel.dispose);

    expect(await viewModel.locateUser(), nextLocation);
    expect(
      viewModel.locationMessage,
      AppStrings.locationPickerApproximate(900),
    );

    nextLocation = const UserLocation(
      latitude: 48.86,
      longitude: 2.35,
      accuracyInMeters: 10,
    );
    locationToReturn = nextLocation;
    await viewModel.locateUser();
    expect(viewModel.locationMessage, isNull);

    locationToReturn = null;
    expect(await viewModel.locateUser(), isNull);
    expect(viewModel.locationMessage, AppStrings.locationPickerUnavailable);
    expect(viewModel.isLocating, isFalse);
  });
}
