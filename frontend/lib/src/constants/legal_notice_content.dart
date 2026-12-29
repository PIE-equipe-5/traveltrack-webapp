import 'package:traveltrack/src/models/app_language.dart';
import 'package:traveltrack/src/models/legal_document.dart';

/// Texte des mentions légales affiché dans l'app (article 6 de la loi
/// n° 2004-575 du 21 juin 2004 pour la confiance dans l'économie numérique).
///
/// Version provisoire : l'éditeur, le contact et le directeur de la
/// publication doivent être complétés et validés par l'équipe avant la mise
/// en production. Toute modification doit être reportée dans les deux
/// langues. Passer [LegalDocument.isDraft] à `false` retire le bandeau
/// "version provisoire" de l'écran.
abstract final class LegalNoticeContent {
  static LegalDocument get document =>
      localized(french: _frenchDocument, english: _englishDocument);

  static const _frenchDocument = LegalDocument(
    title: 'Mentions légales',
    lastUpdatedLabel: 'Dernière mise à jour : décembre 2026',
    isDraft: true,
    sections: [
      LegalDocumentSection(
        heading: '1. Éditeur',
        body:
            'Travel Track est un projet étudiant non commercial réalisé par '
            'l\'équipe 5 du projet d\'innovation en entreprise (PIE), dans le '
            'cadre du Mastère 2 Ingénierie web et innovation digitale.\n\n'
            'Contact : via le dépôt GitHub du projet '
            '(github.com/PIE-equipe-5/traveltrack-webapp).',
      ),
      LegalDocumentSection(
        heading: '2. Directeur de la publication',
        body:
            'L\'équipe projet Travel Track (PIE, équipe 5), joignable par le '
            'contact indiqué ci-dessus.',
      ),
      LegalDocumentSection(
        heading: '3. Hébergement',
        body:
            'Application web : Vercel Inc., 440 N Barranca Ave #4133, '
            'Covina, CA 91723, États-Unis — vercel.com\n\n'
            'Base de données et authentification : Supabase Pte. Ltd., '
            '65 Chulia Street #38-02/03, OCBC Centre, Singapour 049513 — '
            'supabase.com. Les données de l\'application sont hébergées dans '
            'l\'Union européenne.\n\n'
            'API : Render Services, Inc., San Francisco, CA, États-Unis — '
            'render.com',
      ),
      LegalDocumentSection(
        heading: '4. Cartographie et services tiers',
        body:
            'Les cartes utilisent les données © OpenStreetMap '
            '(openstreetmap.org/copyright) et © OpenMapTiles, affichées avec '
            'OpenFreeMap.\n\n'
            'La recherche d\'adresse utilise le service de géocodage de l\'IGN '
            '(Géoplateforme, Base Adresse Nationale). Seul le texte saisi lui '
            'est transmis.\n\n'
            'La mesure d\'audience (PostHog, hébergement dans l\'Union '
            'européenne) n\'est activée qu\'avec ton accord, modifiable à tout '
            'moment depuis ton profil.',
      ),
      LegalDocumentSection(
        heading: '5. Propriété intellectuelle',
        body:
            'Les textes, le nom, le logo et le code de Travel Track '
            'appartiennent à l\'équipe projet, sauf mention contraire. Les '
            'photos et contenus envoyés par les utilisateurs restent leur '
            'propriété (voir les conditions d\'utilisation).',
      ),
      LegalDocumentSection(
        heading: '6. Données personnelles',
        body:
            'Ta position sert uniquement à afficher les quêtes autour de toi '
            'et à valider celles que tu réalises. Elle n\'est jamais revendue '
            'ni transmise à la mesure d\'audience. Tu peux demander l\'accès, '
            'l\'export ou la suppression de tes données via le contact '
            'indiqué ci-dessus.',
      ),
    ],
  );

  static const _englishDocument = LegalDocument(
    title: 'Legal notice',
    lastUpdatedLabel: 'Last updated: December 2026',
    isDraft: true,
    sections: [
      LegalDocumentSection(
        heading: '1. Publisher',
        body:
            'Travel Track is a non-commercial student project created by '
            'team 5 of the corporate innovation project (PIE), as part of '
            'the Mastère 2 in Web Engineering and Digital Innovation.\n\n'
            'Contact: via the project\'s GitHub repository '
            '(github.com/PIE-equipe-5/traveltrack-webapp).',
      ),
      LegalDocumentSection(
        heading: '2. Publication director',
        body:
            'The Travel Track project team (PIE, team 5), reachable through '
            'the contact given above.',
      ),
      LegalDocumentSection(
        heading: '3. Hosting',
        body:
            'Web application: Vercel Inc., 440 N Barranca Ave #4133, Covina, '
            'CA 91723, United States — vercel.com\n\n'
            'Database and authentication: Supabase Pte. Ltd., 65 Chulia '
            'Street #38-02/03, OCBC Centre, Singapore 049513 — supabase.com. '
            'The app\'s data is hosted in the European Union.\n\n'
            'API: Render Services, Inc., San Francisco, CA, United States — '
            'render.com',
      ),
      LegalDocumentSection(
        heading: '4. Maps and third-party services',
        body:
            'The maps use data © OpenStreetMap (openstreetmap.org/copyright) '
            'and © OpenMapTiles, displayed with OpenFreeMap.\n\n'
            'Address search uses the IGN geocoding service (Géoplateforme, '
            'Base Adresse Nationale). Only the text you type is sent to it.\n\n'
            'Usage analytics (PostHog, hosted in the European Union) are '
            'only enabled with your consent, which you can change at any '
            'time from your profile.',
      ),
      LegalDocumentSection(
        heading: '5. Intellectual property',
        body:
            'The texts, name, logo and code of Travel Track belong to the '
            'project team, unless otherwise stated. Photos and content '
            'submitted by users remain their property (see the terms of use).',
      ),
      LegalDocumentSection(
        heading: '6. Personal data',
        body:
            'Your location is used only to show the quests around you and to '
            'validate the ones you complete. It is never sold or shared with '
            'usage analytics. You can request access to, or the export or '
            'deletion of, your data through the contact given above.',
      ),
    ],
  );
}
