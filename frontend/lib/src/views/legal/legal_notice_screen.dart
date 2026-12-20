import 'package:flutter/material.dart';
import 'package:traveltrack/src/viewmodels/legal_notice_viewmodel.dart';
import 'package:traveltrack/src/widgets/legal_document_view.dart';

/// Affiche les mentions légales. Ouvert par-dessus l'écran précédent
/// (profil…), la flèche retour y ramène.
class LegalNoticeScreen extends StatelessWidget {
  const LegalNoticeScreen({
    super.key,
    this.legalNoticeViewModel = const LegalNoticeViewModel(),
  });

  final LegalNoticeViewModel legalNoticeViewModel;

  @override
  Widget build(BuildContext context) {
    final legalNotice = legalNoticeViewModel.legalNotice;
    return Scaffold(
      appBar: AppBar(title: Text(legalNotice.title)),
      body: SafeArea(child: LegalDocumentView(legalDocument: legalNotice)),
    );
  }
}
