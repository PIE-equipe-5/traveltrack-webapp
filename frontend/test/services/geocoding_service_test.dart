import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:traveltrack/src/models/address_suggestion.dart';
import 'package:traveltrack/src/services/geocoding_service.dart';

const _addressFeature = {
  'type': 'Feature',
  'geometry': {
    'type': 'Point',
    'coordinates': [2.360909, 48.855372],
  },
  'properties': {
    'label': '8 Rue de Rivoli 75004 Paris',
    'name': '8 Rue de Rivoli',
    'postcode': '75004',
    'city': 'Paris',
    '_type': 'address',
  },
};

const _placeFeature = {
  'type': 'Feature',
  'geometry': {
    'type': 'Point',
    'coordinates': [2.29424, 48.858264],
  },
  'properties': {
    'name': ['Tour Eiffel'],
    'toponym': 'Tour Eiffel',
    'postcode': ['75007'],
    'city': ['Paris', 'Paris 7e Arrondissement'],
    '_type': 'poi',
  },
};

http.Response _jsonResponse(Object body, {int statusCode = 200}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      statusCode,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('AddressSuggestion.fromGeocodingFeature', () {
    test('lit une adresse (longitude puis latitude en GeoJSON)', () {
      final suggestion = AddressSuggestion.fromGeocodingFeature(
        _addressFeature,
      )!;
      expect(suggestion.label, '8 Rue de Rivoli 75004 Paris');
      expect(suggestion.latitude, 48.855372);
      expect(suggestion.longitude, 2.360909);
    });

    test('compose le libellé d’un lieu à partir de listes', () {
      final suggestion = AddressSuggestion.fromGeocodingFeature(
        _placeFeature,
      )!;
      expect(suggestion.label, 'Tour Eiffel, 75007 Paris');
      expect(suggestion.latitude, 48.858264);
    });

    test('ignore un résultat incomplet', () {
      expect(
        AddressSuggestion.fromGeocodingFeature({
          'geometry': {
            'coordinates': [2.3],
          },
          'properties': {'label': 'Paris'},
        }),
        isNull,
      );
      expect(
        AddressSuggestion.fromGeocodingFeature({
          'geometry': {
            'coordinates': [2.3, 48.8],
          },
          'properties': <String, dynamic>{},
        }),
        isNull,
      );
    });
  });

  group('GeocodingService', () {
    test('interroge la Géoplateforme et renvoie les suggestions', () async {
      Uri? requestedUri;
      final service = GeocodingService(
        httpClient: MockClient((request) async {
          requestedUri = request.url;
          return _jsonResponse({
            'type': 'FeatureCollection',
            'features': [_addressFeature, _placeFeature],
          });
        }),
      );

      final suggestions = await service.searchAddresses('  rue de rivoli ');

      expect(requestedUri?.host, 'data.geopf.fr');
      expect(requestedUri?.path, '/geocodage/search/');
      expect(requestedUri?.queryParameters, {
        'q': 'rue de rivoli',
        'autocomplete': '1',
        'index': 'address,poi',
        'limit': '5',
      });
      expect(suggestions.map((suggestion) => suggestion.label), [
        '8 Rue de Rivoli 75004 Paris',
        'Tour Eiffel, 75007 Paris',
      ]);
    });

    test('n’envoie rien pour un texte trop court', () async {
      var requestCount = 0;
      final service = GeocodingService(
        httpClient: MockClient((request) async {
          requestCount++;
          return _jsonResponse({'features': []});
        }),
      );
      expect(await service.searchAddresses('ab'), isEmpty);
      expect(requestCount, 0);
    });

    test('signale une erreur du service', () async {
      final service = GeocodingService(
        httpClient: MockClient((request) async => http.Response('', 503)),
      );
      await expectLater(
        service.searchAddresses('rue de rivoli'),
        throwsA(isA<GeocodingException>()),
      );
    });

    test('signale une réponse illisible', () async {
      final service = GeocodingService(
        httpClient: MockClient(
          (request) async => _jsonResponse({'unexpected': true}),
        ),
      );
      await expectLater(
        service.searchAddresses('rue de rivoli'),
        throwsA(isA<GeocodingException>()),
      );
    });
  });
}
