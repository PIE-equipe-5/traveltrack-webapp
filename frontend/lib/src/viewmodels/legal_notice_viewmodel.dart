import 'package:traveltrack/src/constants/legal_notice_content.dart';
import 'package:traveltrack/src/models/legal_document.dart';

/// Fournit à l'écran le texte des mentions légales. Le texte est embarqué
/// dans l'app : il n'y a ni chargement ni erreur possible.
class LegalNoticeViewModel {
  const LegalNoticeViewModel();

  LegalDocument get legalNotice => LegalNoticeContent.document;
}
