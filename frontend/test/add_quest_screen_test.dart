import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/address_suggestion.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/models/user_location.dart';
import 'package:traveltrack/src/services/auth_service.dart';
import 'package:traveltrack/src/viewmodels/auth_viewmodel.dart';
import 'package:traveltrack/src/viewmodels/location_picker_viewmodel.dart';
import 'package:traveltrack/src/views/add_quest_screen.dart';

class _FakeAuthService extends AuthService {
  final changes = StreamController<AuthState>.broadcast();
  Session? session;

  @override
  User? get currentUser => session?.user;
  @override
  Session? get currentSession => session;
  @override
  Stream<AuthState> get authStateChanges => changes.stream;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _enter(
  WidgetTester tester,
  String label,
  String value, {
  int? index,
}) async {
  final finder = index == null ? _field(label) : _field(label).at(index);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, value);
}

Future<void> _submit(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Ajouter la quête'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Ajouter la quête'));
  await tester.pumpAndSettle();
}

const _eiffelTower = AddressSuggestion(
  label: 'Tour Eiffel, 75007 Paris',
  latitude: 48.858264,
  longitude: 2.29424,
);

/// Sélecteur de lieu sans réseau ni GPS : renvoie toujours la tour Eiffel,
/// et une position approximative pour « Utiliser ma position ».
LocationPickerViewModel _fakeLocationPicker() => LocationPickerViewModel(
  searchAddresses: (query) async =>
      query.toLowerCase().contains('eif') ? const [_eiffelTower] : const [],
  requestCurrentLocation: () async => const UserLocation(
    latitude: 48.86,
    longitude: 2.35,
    accuracyInMeters: 900,
  ),
  searchDelay: Duration.zero,
);

GoRouter _router(
  Future<void> Function(NewQuest) create, {
  String initialLocation = '/new',
}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => Scaffold(
        body: TextButton(
          onPressed: () => context.push('/new'),
          child: const Text('Ouvrir'),
        ),
      ),
    ),
    GoRoute(
      path: '/new',
      builder: (context, state) => AddQuestScreen(
        createQuest: create,
        createLocationPicker: _fakeLocationPicker,
        mapBackground: const SizedBox.shrink(),
      ),
    ),
    GoRoute(
      path: '/quests',
      builder: (context, state) => const Scaffold(body: Text('Liste')),
    ),
  ],
);

void main() {
  test(
    'le rôle (editor ou admin) provient uniquement des métadonnées applicatives',
    () async {
      final service = _FakeAuthService();
      final auth = AuthViewModel(authService: service);
      User user(Map<String, dynamic> app, Map<String, dynamic> metadata) =>
          User(
            id: 'id',
            appMetadata: app,
            userMetadata: metadata,
            aud: 'authenticated',
            createdAt: '2026-01-01',
          );
      Session session(User user) =>
          Session(accessToken: 'test', tokenType: 'bearer', user: user);

      expect(auth.canCreateQuests, isFalse);
      service.session = session(user({}, {'role': 'admin'}));
      expect(auth.canCreateQuests, isFalse);
      service.session = session(user({'role': 'user'}, {}));
      expect(auth.canCreateQuests, isFalse);
      service.session = session(user({'role': 'editor'}, {}));
      expect(auth.canCreateQuests, isTrue);
      service.session = session(user({'role': 'admin'}, {}));
      expect(auth.canCreateQuests, isTrue);
      auth.dispose();
      await service.changes.close();
    },
  );

  testWidgets('valide les champs et envoie les valeurs correctes', (
    tester,
  ) async {
    NewQuest? sent;
    final router = _router((quest) async => sent = quest);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await _submit(tester);
    expect(sent, isNull);
    expect(find.text('Ce champ est obligatoire.'), findsWidgets);

    await _enter(tester, 'Titre *', '  Nouvelle quête  ');
    await _enter(tester, 'Adresse de départ *', '  Paris  ');
    await _enter(tester, 'Latitude *', '91');
    await _enter(tester, 'Longitude *', '2,5');
    await _enter(tester, 'Rayon de validation en mètres *', '0');
    await _submit(tester);
    expect(sent, isNull);
    expect(find.text('Saisis un nombre entre -90.0 et 90.0.'), findsOneWidget);
    expect(
      find.text('Saisis un entier entre 1 et 2147483647.'),
      findsOneWidget,
    );

    await _enter(tester, 'Latitude *', '48,5');
    await _enter(tester, 'Rayon de validation en mètres *', '125');
    await _enter(tester, 'XP *', '50');
    await _enter(tester, 'Description (facultatif)', 'Description');
    await _enter(
      tester,
      'URL de l’image (facultatif)',
      'https://example.com/image.jpg',
    );
    await _submit(tester);
    expect(find.text('Liste'), findsOneWidget);
    expect(sent?.steps, isEmpty);
    expect(sent?.toJson(), {
      'title': 'Nouvelle quête',
      'category': 'histoire',
      'description': 'Description',
      'xp': 50,
      'image_url': 'https://example.com/image.jpg',
      'lat': 48.5,
      'lng': 2.5,
      'start_address': 'Paris',
      'validation_radius_meters': 125,
    });
  });

  testWidgets('valide et envoie les étapes dans leur ordre', (tester) async {
    NewQuest? sent;
    final router = _router((quest) async => sent = quest);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await _enter(tester, 'Titre *', 'Quête');
    await _enter(tester, 'Adresse de départ *', 'Paris');
    await _enter(tester, 'Latitude *', '48');
    await _enter(tester, 'Longitude *', '2');

    await tester.ensureVisible(find.text(AppStrings.questStepAdd));
    await tester.tap(find.text(AppStrings.questStepAdd));
    await tester.pumpAndSettle();
    await _submit(tester);
    expect(sent, isNull);
    expect(find.text('Ce champ est obligatoire.'), findsWidgets);

    await _enter(tester, AppStrings.questStepTitle, ' Première étape ');
    await _enter(tester, AppStrings.questStepDescription, ' Description ');
    await _enter(tester, AppStrings.questStepLatitude, '91');
    await _enter(tester, AppStrings.questStepLongitude, '2,5');
    await _enter(tester, AppStrings.questStepRadius, '0');
    await _submit(tester);
    expect(sent, isNull);
    expect(find.text('Saisis un nombre entre -90.0 et 90.0.'), findsOneWidget);
    expect(
      find.text('Saisis un entier entre 1 et 2147483647.'),
      findsOneWidget,
    );

    await _enter(tester, AppStrings.questStepLatitude, '48,5');
    await _enter(tester, AppStrings.questStepRadius, '125');
    await tester.ensureVisible(find.text(AppStrings.questStepAdd));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.questStepAdd));
    await tester.pumpAndSettle();
    await _enter(tester, AppStrings.questStepTitle, 'Deuxième étape', index: 1);
    await _enter(tester, AppStrings.questStepDescription, 'Suite', index: 1);
    await _enter(tester, AppStrings.questStepLatitude, '-90', index: 1);
    await _enter(tester, AppStrings.questStepLongitude, '180', index: 1);
    await _submit(tester);
    expect(sent?.steps.map((step) => step.toJson()).toList(), [
      {
        'title': 'Première étape',
        'description': 'Description',
        'lat': 48.5,
        'lng': 2.5,
        'validation_radius_meters': 125,
      },
      {
        'title': 'Deuxième étape',
        'description': 'Suite',
        'lat': -90.0,
        'lng': 180.0,
        'validation_radius_meters': 100,
      },
    ]);
  });

  testWidgets('limite à cinq étapes et conserve les étapes après suppression', (
    tester,
  ) async {
    final router = _router((quest) async {});
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    for (var index = 0; index < 5; index++) {
      await tester.ensureVisible(find.text(AppStrings.questStepAdd));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.questStepAdd));
      await tester.pumpAndSettle();
    }
    expect(find.text('Étape 5'), findsOneWidget);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNull,
    );

    final secondTitle = _field(AppStrings.questStepTitle).at(1);
    await tester.ensureVisible(secondTitle);
    await tester.enterText(secondTitle, 'Étape conservée');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip(AppStrings.questStepRemove(1)));
    await tester.tap(find.byTooltip(AppStrings.questStepRemove(1)));
    await tester.pumpAndSettle();
    expect(find.text('Étape conservée'), findsOneWidget);
    expect(find.text('Étape 5'), findsNothing);
    expect(
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('une erreur de sauvegarde laisse le formulaire et les données', (
    tester,
  ) async {
    final router = _router((quest) async => throw StateError('refusé'));
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await _enter(tester, 'Titre *', 'Quête');
    await _enter(tester, 'Adresse de départ *', 'Paris');
    await _enter(tester, 'Latitude *', '48');
    await _enter(tester, 'Longitude *', '2');
    await _submit(tester);
    expect(
      find.text(
        'Impossible d’ajouter la quête. Vérifie tes droits et réessaie.',
      ),
      findsOneWidget,
    );
    expect(find.text('Quête'), findsOneWidget);
    expect(find.text('Ajouter la quête'), findsOneWidget);
  });

  testWidgets('empêche les doubles envois et revient à la liste', (
    tester,
  ) async {
    final pending = Completer<void>();
    var calls = 0;
    final router = _router((quest) {
      calls++;
      return pending.future;
    }, initialLocation: '/');
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await _enter(tester, 'Titre *', 'Quête');
    await _enter(tester, 'Adresse de départ *', 'Paris');
    await _enter(tester, 'Latitude *', '48');
    await _enter(tester, 'Longitude *', '2');
    await _submit(tester);
    expect(calls, 1);
    expect(find.text('Enregistrement...'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Ouvrir'), findsOneWidget);
  });

  testWidgets('remplit l’adresse et les coordonnées depuis une suggestion', (
    tester,
  ) async {
    NewQuest? sent;
    final router = _router((quest) async => sent = quest);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await _enter(tester, 'Titre *', 'Quête');
    await _enter(tester, 'Adresse de départ *', 'tour eif');
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Tour Eiffel, 75007 Paris'), findsOneWidget);
    await tester.tap(find.text('Tour Eiffel, 75007 Paris'));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNothing);
    expect(find.text('48.858264'), findsOneWidget);
    expect(find.text('2.294240'), findsOneWidget);
    await _submit(tester);
    expect(sent?.startAddress, 'Tour Eiffel, 75007 Paris');
    expect(sent?.lat, 48.858264);
    expect(sent?.lng, 2.29424);
  });

  testWidgets('indique quand aucune adresse ne correspond', (tester) async {
    final router = _router((quest) async {});
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await _enter(tester, 'Adresse de départ *', 'nulle part');
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addressSearchNoResult), findsOneWidget);
  });

  testWidgets('« Utiliser ma position » remplit les coordonnées et prévient '
      'si la position est approximative', (tester) async {
    final router = _router((quest) async {});
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final useMyLocation = find.text(AppStrings.locationPickerUseMyLocation);
    await tester.ensureVisible(useMyLocation.first);
    await tester.pumpAndSettle();
    await tester.tap(useMyLocation.first);
    await tester.pumpAndSettle();
    expect(find.text('48.860000'), findsOneWidget);
    expect(find.text('2.350000'), findsOneWidget);
    expect(find.text(AppStrings.locationPickerApproximate(900)), findsOneWidget);
  });
}
