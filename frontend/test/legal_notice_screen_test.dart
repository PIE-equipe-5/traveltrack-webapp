import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:traveltrack/src/constants/app_strings.dart';
import 'package:traveltrack/src/constants/legal_notice_content.dart';
import 'package:traveltrack/src/views/legal/legal_notice_screen.dart';

void main() {
  testWidgets('affiche les mentions légales avec les hébergeurs', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LegalNoticeScreen()));

    expect(find.text(LegalNoticeContent.document.title), findsOneWidget);
    expect(find.text(AppStrings.legalDocumentDraftNotice), findsOneWidget);
    expect(find.text('1. Éditeur'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('3. Hébergement'), 200);
    expect(find.textContaining('Vercel Inc.'), findsOneWidget);
    expect(find.textContaining('Supabase'), findsOneWidget);
  });
}
