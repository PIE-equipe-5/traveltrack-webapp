import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/quest_progress.dart';
import 'package:traveltrack/src/widgets/active_quest_panel.dart';

QuestProgress _progress(String status) => QuestProgress.fromJson({
  'id': 'quest-1',
  'title': 'Quête',
  'category': 'histoire',
  'description': 'Description',
  'xp': 80,
  'image_url': null,
  'lat': 48.85,
  'lng': 2.35,
  'start_address': 'Paris',
  'validation_radius_meters': 100,
  'status': status,
  'steps': <Map<String, dynamic>>[],
});

Future<void> _pumpPanel(
  WidgetTester tester,
  QuestProgress progress, {
  required VoidCallback onStop,
}) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: ActiveQuestPanel(
        progress: progress,
        isVerifying: false,
        errorMessage: null,
        onCollapse: () {},
        onVerify: () {},
        onStop: onStop,
      ),
    ),
  ),
);

void main() {
  testWidgets('une quête réussie affiche le succès et le bouton Terminer', (
    tester,
  ) async {
    var stopCount = 0;
    await _pumpPanel(
      tester,
      _progress('location_verified'),
      onStop: () => stopCount++,
    );

    expect(find.text(AppStrings.questSucceeded), findsOneWidget);
    expect(find.text(AppStrings.questExperienceEarned(80)), findsOneWidget);
    expect(find.text(AppStrings.questValidateLocation), findsNothing);
    expect(find.text(AppStrings.questStop), findsNothing);

    await tester.tap(find.text(AppStrings.questFinish));
    expect(stopCount, 1);
  });

  testWidgets('une quête en cours propose la validation et l’arrêt', (
    tester,
  ) async {
    await _pumpPanel(tester, _progress('in_progress'), onStop: () {});

    expect(find.text(AppStrings.questValidateLocation), findsOneWidget);
    expect(find.text(AppStrings.questStop), findsOneWidget);
    expect(find.text(AppStrings.questSucceeded), findsNothing);
  });
}
