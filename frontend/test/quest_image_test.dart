import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/models/quest.dart';
import 'package:traveltrack/src/widgets/quest_card.dart';
import 'package:traveltrack/src/widgets/quest_image.dart';

void main() {
  testWidgets('utilise le paysage par défaut quand aucune URL ne figure', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: QuestImage(imageUrl: '  ', width: 120, height: 80),
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      image.image,
      const NetworkImage('https://picsum.photos/seed/eiffel/400/300'),
    );
    expect(image.width, 120);
    expect(image.height, 80);
    expect(tester.takeException(), isNull);
  });

  testWidgets('utilise une URL personnalisée quand elle est fournie', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: QuestImage(imageUrl: 'https://example.com/quest.jpg'),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, const NetworkImage('https://example.com/quest.jpg'));
  });

  for (final imageUrl in [null, '', '  ']) {
    testWidgets('affiche le paysage pour image_url=$imageUrl en base', (
      tester,
    ) async {
      final quest = Quest.fromJson({
        'id': 'quest-id',
        'title': 'Quête',
        'category': 'nature',
        'description': '',
        'xp': 0,
        'image_url': imageUrl,
        'lat': 48.0,
        'lng': 2.0,
        'start_address': 'Paris',
        'validation_radius_meters': 100,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: QuestCard(quest: quest)),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        image.image,
        const NetworkImage('https://picsum.photos/seed/eiffel/400/300'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
