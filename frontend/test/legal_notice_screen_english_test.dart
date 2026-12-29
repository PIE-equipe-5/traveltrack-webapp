import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/models/app_language.dart';
import 'package:traveltrack/src/views/legal/legal_notice_screen.dart';

void main() {
  testWidgets('affiche les mentions légales en anglais', (tester) async {
    AppLanguage.current = AppLanguage.english;
    addTearDown(() => AppLanguage.current = AppLanguage.french);

    await tester.pumpWidget(const MaterialApp(home: LegalNoticeScreen()));

    expect(find.text('Legal notice'), findsOneWidget);
    expect(find.text(AppStrings.legalDocumentDraftNotice), findsOneWidget);
    expect(find.text('1. Publisher'), findsOneWidget);
  });
}
