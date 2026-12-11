/// Textes affichés à l'utilisateur.
abstract final class AppStrings {
  static const analyticsConsentTitle =
      'Nous aider à améliorer l\'application ?';
  static const analyticsConsentDescription =
      'Avec ton accord, nous mesurons les écrans consultés, les inscriptions et '
      'les connexions pour comprendre ce qui fonctionne. Ces statistiques sont '
      'hébergées dans l\'Union européenne par PostHog et ne contiennent ni ta '
      'position GPS, ni tes photos, ni ton adresse email.';
  static const analyticsConsentChangeLater =
      'Tu peux changer d\'avis à tout moment depuis ton profil.';
  static const analyticsConsentAccept = 'Accepter';
  static const analyticsConsentDecline = 'Refuser';
  static const analyticsConsentSaveError =
      'Impossible d\'enregistrer ton choix. Réessaie.';
  static const analyticsConsentSettingTitle = 'Mesure d\'audience';
  static const analyticsConsentSettingDescription =
      'Partager des statistiques d\'utilisation pour améliorer l\'application.';

  static const messageDialogCloseButton = 'OK';
  static const backButtonTooltip = 'Retour';
  static const resetMapNorthButtonLabel = 'Remettre le nord en haut';

  static const questStepsTitle = 'Étapes (facultatif, 5 maximum)';
  static const questStepAdd = 'Ajouter une étape';
  static const questStepTitle = 'Titre de l’étape *';
  static const questStepDescription = 'Description de l’étape *';
  static const questStepLatitude = 'Latitude de l’étape *';
  static const questStepLongitude = 'Longitude de l’étape *';
  static const questStepRadius = 'Rayon de validation de l’étape en mètres *';
  static String questStepNumber(int number) => 'Étape $number';
  static String questStepRemove(int number) => 'Supprimer l’étape $number';

  static const termsAcceptancePrefix = 'J\'accepte les ';
  static const termsOfUseLinkLabel = 'conditions d\'utilisation';
  static const legalDocumentDraftNotice =
      'Version provisoire : ce texte est en cours de rédaction et sera '
      'remplacé par la version définitive.';
  static const signInFailedTitle = 'Connexion échouée';
}
