import 'package:traveltrack/src/models/app_language.dart';
import 'package:traveltrack/src/models/legal_document.dart';

/// Texte des conditions d'utilisation affiché dans l'app.
///
/// Version provisoire rédigée à partir du périmètre du MVP : elle doit être
/// relue et remplacée par le texte validé par l'équipe avant la mise en
/// production. Toute modification doit être reportée dans les deux langues.
/// Passer [LegalDocument.isDraft] à `false` retire le bandeau
/// "version provisoire" de l'écran.
abstract final class TermsOfUseContent {
  static LegalDocument get document =>
      localized(french: _frenchDocument, english: _englishDocument);

  static const _frenchDocument = LegalDocument(
    title: 'Conditions d\'utilisation',
    lastUpdatedLabel: 'Dernière mise à jour : novembre 2026',
    isDraft: true,
    sections: [
      LegalDocumentSection(
        heading: '1. Objet',
        body:
            'Les présentes conditions encadrent l\'utilisation de l\'application '
            'TravelTrack, qui propose de découvrir une ville à travers des '
            'quêtes culturelles, gastronomiques et historiques géolocalisées. '
            'En créant un compte, tu acceptes ces conditions.',
      ),
      LegalDocumentSection(
        heading: '2. Création de compte',
        body:
            'Tu dois fournir une adresse email valide et choisir un mot de '
            'passe. Tu es responsable de la confidentialité de tes '
            'identifiants et de toute activité réalisée depuis ton compte.',
      ),
      LegalDocumentSection(
        heading: '3. Quêtes et validation',
        body:
            'Une quête est validée grâce à une photo prise sur place et à la '
            'vérification de ta position GPS. Toute tentative de contourner '
            'ce système (photo qui ne correspond pas au lieu, position '
            'falsifiée…) peut entraîner l\'annulation de la quête ou la '
            'suspension du compte.',
      ),
      LegalDocumentSection(
        heading: '4. Photos publiées',
        body:
            'Tu restes propriétaire des photos que tu envoies. Elles peuvent '
            'être vérifiées par l\'équipe de modération, qui peut retirer '
            'toute photo inappropriée, illégale ou portant atteinte aux droits '
            'd\'autrui. N\'envoie pas de photo où des personnes sont '
            'reconnaissables sans leur accord.',
      ),
      LegalDocumentSection(
        heading: '5. Comportement sur place',
        body:
            'Les quêtes se déroulent dans l\'espace public. Respecte le code '
            'de la route, les lieux visités, leurs règles d\'accès et les '
            'personnes que tu croises. TravelTrack ne peut être tenu '
            'responsable d\'un incident survenu pendant une quête.',
      ),
      LegalDocumentSection(
        heading: '6. Géolocalisation et données personnelles',
        body:
            'Ta position est utilisée uniquement pour afficher les quêtes '
            'autour de toi et valider celles que tu réalises. Elle n\'est '
            'jamais revendue. Tes données sont hébergées dans l\'Union '
            'européenne. Tu peux à tout moment demander l\'export ou la '
            'suppression de tes données.',
      ),
      LegalDocumentSection(
        heading: '7. Suppression du compte',
        body:
            'Tu peux supprimer ton compte quand tu le souhaites. TravelTrack '
            'peut suspendre ou supprimer un compte qui ne respecte pas ces '
            'conditions.',
      ),
      LegalDocumentSection(
        heading: '8. Évolution des conditions',
        body:
            'Ces conditions peuvent évoluer. En cas de changement important, '
            'tu en seras informé dans l\'application avant leur entrée en '
            'vigueur.',
      ),
    ],
  );

  static const _englishDocument = LegalDocument(
    title: 'Terms of use',
    lastUpdatedLabel: 'Last updated: November 2026',
    isDraft: true,
    sections: [
      LegalDocumentSection(
        heading: '1. Purpose',
        body:
            'These terms govern the use of the TravelTrack app, which lets '
            'you discover a city through geolocated cultural, food and '
            'history quests. By creating an account, you accept these terms.',
      ),
      LegalDocumentSection(
        heading: '2. Creating an account',
        body:
            'You must provide a valid email address and choose a password. '
            'You are responsible for keeping your login details confidential '
            'and for all activity carried out from your account.',
      ),
      LegalDocumentSection(
        heading: '3. Quests and validation',
        body:
            'A quest is validated using a photo taken on site and a check of '
            'your GPS location. Any attempt to bypass this system (a photo '
            'that does not match the place, a falsified location…) may lead '
            'to the quest being cancelled or the account being suspended.',
      ),
      LegalDocumentSection(
        heading: '4. Published photos',
        body:
            'You remain the owner of the photos you submit. They may be '
            'reviewed by the moderation team, which may remove any photo '
            'that is inappropriate, illegal or infringes the rights of '
            'others. Do not submit photos in which people are recognizable '
            'without their consent.',
      ),
      LegalDocumentSection(
        heading: '5. Behavior on site',
        body:
            'Quests take place in public spaces. Respect traffic laws, the '
            'places you visit, their access rules and the people you meet. '
            'TravelTrack cannot be held responsible for an incident '
            'occurring during a quest.',
      ),
      LegalDocumentSection(
        heading: '6. Geolocation and personal data',
        body:
            'Your location is used only to show the quests around you and to '
            'validate the ones you complete. It is never sold. Your data is '
            'hosted in the European Union. You can request the export or '
            'deletion of your data at any time.',
      ),
      LegalDocumentSection(
        heading: '7. Deleting your account',
        body:
            'You can delete your account whenever you wish. TravelTrack may '
            'suspend or delete an account that does not comply with these '
            'terms.',
      ),
      LegalDocumentSection(
        heading: '8. Changes to the terms',
        body:
            'These terms may change. In the event of a significant change, '
            'you will be informed in the app before it takes effect.',
      ),
    ],
  );
}
