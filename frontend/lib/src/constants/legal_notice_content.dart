import 'package:traveltrack/src/models/legal_document.dart';

/// Texte des mentions légales affiché dans l'app (article 6 de la loi
/// n° 2004-575 du 21 juin 2004 pour la confiance dans l'économie numérique).
///
/// Version provisoire : l'éditeur, le contact et le directeur de la
/// publication doivent être complétés et validés par l'équipe avant la mise
/// en production. Passer [LegalDocument.isDraft] à `false` retire le bandeau
/// "version provisoire" de l'écran.
abstract final class LegalNoticeContent {
  static const document = LegalDocument(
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
}
