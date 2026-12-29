import 'package:traveltrack/src/models/app_language.dart';

/// Textes affichés à l'utilisateur, en français et en anglais. Les textes
/// identiques dans les deux langues restent de simples constantes.
abstract final class AppStrings {
  static String get analyticsConsentTitle => localized(
    french: 'Nous aider à améliorer l\'application ?',
    english: 'Help us improve the app?',
  );
  static String get analyticsConsentDescription => localized(
    french:
        'Avec ton accord, nous mesurons les écrans consultés, les inscriptions et '
        'les connexions pour comprendre ce qui fonctionne. Ces statistiques sont '
        'hébergées dans l\'Union européenne par PostHog et ne contiennent ni ta '
        'position GPS, ni tes photos, ni ton adresse email.',
    english:
        'With your consent, we measure the screens viewed, sign-ups and '
        'logins to understand what works. These statistics are hosted in '
        'the European Union by PostHog and contain neither your GPS '
        'location, nor your photos, nor your email address.',
  );
  static String get analyticsConsentChangeLater => localized(
    french: 'Tu peux changer d\'avis à tout moment depuis ton profil.',
    english: 'You can change your mind at any time from your profile.',
  );
  static String get analyticsConsentAccept =>
      localized(french: 'Accepter', english: 'Accept');
  static String get analyticsConsentDecline =>
      localized(french: 'Refuser', english: 'Decline');
  static String get analyticsConsentSaveError => localized(
    french: 'Impossible d\'enregistrer ton choix. Réessaie.',
    english: 'Your choice couldn\'t be saved. Try again.',
  );
  static String get analyticsConsentSettingTitle =>
      localized(french: 'Mesure d\'audience', english: 'Usage analytics');
  static String get analyticsConsentSettingDescription => localized(
    french:
        'Partager des statistiques d\'utilisation pour améliorer l\'application.',
    english: 'Share usage statistics to help improve the app.',
  );

  static const messageDialogCloseButton = 'OK';
  static String get backButtonTooltip =>
      localized(french: 'Retour', english: 'Back');
  static String get resetMapNorthButtonLabel => localized(
    french: 'Remettre le nord en haut',
    english: 'Reset map to north',
  );

  static String get questStepsTitle => localized(
    french: 'Étapes (facultatif, 5 maximum)',
    english: 'Steps (optional, 5 maximum)',
  );
  static String get questStepAdd =>
      localized(french: 'Ajouter une étape', english: 'Add a step');
  static String get questStepTitle =>
      localized(french: 'Titre de l’étape *', english: 'Step title *');
  static String get questStepDescription => localized(
    french: 'Description de l’étape *',
    english: 'Step description *',
  );
  static String get questStepLatitude =>
      localized(french: 'Latitude de l’étape *', english: 'Step latitude *');
  static String get questStepLongitude =>
      localized(french: 'Longitude de l’étape *', english: 'Step longitude *');
  static String get questStepRadius => localized(
    french: 'Rayon de validation de l’étape en mètres *',
    english: 'Step validation radius in meters *',
  );
  static String questStepNumber(int number) =>
      localized(french: 'Étape $number', english: 'Step $number');
  static String questStepRemove(int number) => localized(
    french: 'Supprimer l’étape $number',
    english: 'Remove step $number',
  );
  static String get questMission =>
      localized(french: 'Ta mission', english: 'Your mission');
  static String get questStart =>
      localized(french: 'Commencer la quête', english: 'Start quest');
  static String get questResume =>
      localized(french: 'Reprendre la quête', english: 'Resume quest');
  static String get questStop =>
      localized(french: 'Arrêter la quête', english: 'Stop quest');
  static String get questStopConfirmationTitle =>
      localized(french: 'Arrêter la quête ?', english: 'Stop this quest?');
  static String get questStopConfirmationMessage => localized(
    french:
        'Ta progression est conservée. Tu pourras reprendre cette quête plus tard.',
    english: 'Your progress is saved. You can resume this quest later.',
  );
  static String get questStopConfirm =>
      localized(french: 'Arrêter', english: 'Stop');
  static String get questStopCancel =>
      localized(french: 'Continuer la quête', english: 'Continue quest');
  static String get questPanelCollapse => localized(
    french: 'Masquer la quête en cours',
    english: 'Hide current quest',
  );
  static String get questPanelExpand => localized(
    french: 'Afficher la quête en cours',
    english: 'Show current quest',
  );
  static String get nearbyQuestPanel =>
      localized(french: 'Quête à proximité', english: 'Nearby quest');
  static String get nearbyQuestPanelCollapse => localized(
    french: 'Masquer la quête à proximité',
    english: 'Hide nearby quest',
  );
  static String get nearbyQuestStart =>
      localized(french: 'Faire la quête', english: 'Do this quest');
  static String get nearbyQuestDirections => localized(
    french: 'Itinéraire vers la quête',
    english: 'Directions to the quest',
  );
  static String nearbyQuestSummary(double distanceInMeters, int experience) =>
      '${questDistanceValue(distanceInMeters)} · +$experience XP';
  static String get mapSearchHint => localized(
    french: 'Rechercher une quête...',
    english: 'Search for a quest...',
  );
  static String get mapAllCategories =>
      localized(french: 'Toutes', english: 'All');
  static String get mapQuestsLoadError => localized(
    french: 'Impossible de charger les quêtes.',
    english: 'Quests couldn\'t be loaded.',
  );
  static String get mapBackgroundLoadError => localized(
    french: 'Impossible de charger le fond de carte.',
    english: 'The map background couldn\'t be loaded.',
  );
  static String get mapLinkOpenError => localized(
    french: 'Impossible d\'ouvrir le lien.',
    english: 'The link couldn\'t be opened.',
  );
  static const mapAttributionOpenMapTiles = '© OpenMapTiles';
  static const mapAttributionOpenStreetMap = '© OpenStreetMap';
  static const mapAttributionSeparator = ' · ';
  static String get nearbyQuestPrevious =>
      localized(french: 'Quête précédente', english: 'Previous quest');
  static String get nearbyQuestNext =>
      localized(french: 'Quête suivante', english: 'Next quest');
  static String nearbyQuestPosition(int position, int count) =>
      '$position / $count';
  static String get questValidateLocation =>
      localized(french: 'Valider ma position', english: 'Validate my location');
  static String get questLocationUnavailable => localized(
    french: 'Active la localisation et attends une position avant de valider.',
    english: 'Turn on location and wait for a position before validating.',
  );
  static String get questSucceeded =>
      localized(french: 'Quête réussie !', english: 'Quest completed!');
  static String questExperienceEarned(int experience) => localized(
    french: '+$experience XP gagnés',
    english: '+$experience XP earned',
  );
  static String get questFinish =>
      localized(french: 'Terminer', english: 'Finish');
  static String get questFinishedBadge =>
      localized(french: 'Réussie', english: 'Completed');
  static String get questHistoryLoadError => localized(
    french: 'Impossible de charger tes quêtes réussies.',
    english: 'Your completed quests couldn\'t be loaded.',
  );

  // Profil : progression
  static String get profileFinishedQuests =>
      localized(french: 'Quêtes réussies', english: 'Completed quests');
  static String get profileExperience =>
      localized(french: 'XP gagnés', english: 'XP earned');
  static const profileStatUnknown = '—';
  static String get profileQuestsTab =>
      localized(french: 'Quêtes', english: 'Quests');
  static const profilePhotosTab = 'Photos';
  static String get profileLegalSection =>
      localized(french: 'Informations légales', english: 'Legal information');
  static String get legalTermsOfUseLink =>
      localized(french: 'Conditions d’utilisation', english: 'Terms of use');
  static String get legalNoticeLink =>
      localized(french: 'Mentions légales', english: 'Legal notice');
  static String get profileNoFinishedQuest => localized(
    french: 'Tu n’as pas encore réussi de quête. Lance-toi depuis la carte !',
    english: 'You haven\'t completed any quests yet. Start one from the map!',
  );
  static String get profilePhotosUnavailable => localized(
    french: 'Les photos de ton profil ne sont pas encore disponibles.',
    english: 'Your profile photos aren\'t available yet.',
  );
  static String profileQuestFinishedOn(DateTime finishedAt) => localized(
    french:
        'Réussie le ${finishedAt.day.toString().padLeft(2, '0')}/'
        '${finishedAt.month.toString().padLeft(2, '0')}/${finishedAt.year}',
    // Mois en lettres : 05/12 se lirait « 12 mai » aux États-Unis.
    english:
        'Completed on ${finishedAt.day} '
        '${_englishMonths[finishedAt.month - 1]} ${finishedAt.year}',
  );
  static const _englishMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static String get questNoSteps => localized(
    french: 'Rejoins le lieu de la quête.',
    english: 'Go to the quest location.',
  );
  static String get questProgressError => localized(
    french: 'Impossible de charger la progression.',
    english: 'Your progress couldn\'t be loaded.',
  );
  static String get questSessionExpired => localized(
    french: 'Ta session a expiré. Reconnecte-toi pour continuer.',
    english: 'Your session has expired. Log in again to continue.',
  );
  static String get questValidationError => localized(
    french: 'Impossible de vérifier ta position.',
    english: 'Your location couldn\'t be verified.',
  );
  static String get questInvalidLocation => localized(
    french: 'Position GPS invalide.',
    english: 'Invalid GPS position.',
  );
  static String get questNotFound =>
      localized(french: 'Quête introuvable.', english: 'Quest not found.');
  static String get questStepNotFound =>
      localized(french: 'Étape introuvable.', english: 'Step not found.');
  static String get questStepOutOfOrder => localized(
    french: 'Valide d’abord les étapes précédentes.',
    english: 'Validate the previous steps first.',
  );
  static String get questStepRequired => localized(
    french: 'Cette quête se valide étape par étape.',
    english: 'This quest is validated step by step.',
  );
  static String get questLocationTooFar => localized(
    french: 'Tu es trop loin du point de validation.',
    english: 'You are too far from the validation point.',
  );
  static const questDistance = 'Distance';
  static String get questDistanceLoading =>
      localized(french: 'Localisation…', english: 'Locating…');
  static String get questDistanceUnavailable =>
      localized(french: 'Indisponible', english: 'Unavailable');
  static String questDistanceValue(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';
  static String questExperience(int experience) => '$experience XP';
  static String get questSteps => localized(french: 'Étapes', english: 'Steps');
  static String get questGain => localized(french: 'Gain', english: 'Reward');
  static String get questRetry =>
      localized(french: 'Réessayer', english: 'Try again');
  static String questStepMarker(int number) => questStepNumber(number);

  // Formulaire de création de quête
  static String get addQuestScreenTitle =>
      localized(french: 'Ajouter une quête', english: 'Add a quest');
  static String get questFormTitle =>
      localized(french: 'Titre *', english: 'Title *');
  static String get questFormCategory =>
      localized(french: 'Catégorie *', english: 'Category *');
  static String get questFormDescription => localized(
    french: 'Description (facultatif)',
    english: 'Description (optional)',
  );
  static const questFormExperience = 'XP *';
  static String get questFormImageUrl => localized(
    french: 'URL de l’image (facultatif)',
    english: 'Image URL (optional)',
  );
  static String get questFormAddress =>
      localized(french: 'Adresse de départ *', english: 'Starting address *');
  static String get questFormLocationHelp => localized(
    french: 'Tape une adresse ou un lieu, puis vérifie le point sur la carte.',
    english: 'Type an address or a place, then check the point on the map.',
  );
  static const questFormLatitude = 'Latitude *';
  static const questFormLongitude = 'Longitude *';
  static String get questFormRadius => localized(
    french: 'Rayon de validation en mètres *',
    english: 'Validation radius in meters *',
  );
  static String get questFormRequired => localized(
    french: 'Ce champ est obligatoire.',
    english: 'This field is required.',
  );
  static String questFormCoordinateRange(double minimum, double maximum) =>
      localized(
        french: 'Saisis un nombre entre $minimum et $maximum.',
        english: 'Enter a number between $minimum and $maximum.',
      );
  static String questFormIntegerRange(int minimum) => localized(
    french: 'Saisis un entier entre $minimum et 2147483647.',
    english: 'Enter a whole number between $minimum and 2147483647.',
  );
  static String get questFormInvalidImageUrl => localized(
    french: 'Saisis une URL HTTP ou HTTPS valide.',
    english: 'Enter a valid HTTP or HTTPS URL.',
  );
  static String get questFormSaveError => localized(
    french: 'Impossible d’ajouter la quête. Vérifie tes droits et réessaie.',
    english:
        'The quest couldn\'t be added. Check your permissions and try again.',
  );
  static String get questFormSaved => localized(
    french: 'Quête ajoutée avec succès.',
    english: 'Quest added successfully.',
  );
  static String get questFormSaving =>
      localized(french: 'Enregistrement...', english: 'Saving...');
  static String get questFormSubmit =>
      localized(french: 'Ajouter la quête', english: 'Add quest');
  static String get questStepPlaceSearch => localized(
    french: 'Rechercher un lieu (facultatif)',
    english: 'Search for a place (optional)',
  );

  // Choix d'un lieu (adresse, carte, position)
  static String get addressSearchHint => localized(
    french: 'Ex. 8 rue de Rivoli, Tour Eiffel…',
    english: 'E.g. 8 rue de Rivoli, Eiffel Tower…',
  );
  static String get addressSearchNoResult => localized(
    french: 'Aucune adresse trouvée.',
    english: 'No address found.',
  );
  static String get addressSearchError => localized(
    french: 'Recherche d’adresse indisponible. Place le point sur la carte.',
    english: 'Address search is unavailable. Place the point on the map.',
  );
  static String get locationPickerMapHint => localized(
    french: 'Appuie sur la carte pour placer ou déplacer le point.',
    english: 'Tap the map to place or move the point.',
  );
  static String get locationPickerMapLabel => localized(
    french: 'Carte pour placer le lieu',
    english: 'Map for placing the location',
  );
  static String get locationPickerUseMyLocation =>
      localized(french: 'Utiliser ma position', english: 'Use my location');
  static String get locationPickerUnavailable => localized(
    french: 'Position indisponible. Vérifie l’autorisation de localisation.',
    english: 'Location unavailable. Check your location permission.',
  );
  static String locationPickerApproximate(double accuracyInMeters) => localized(
    french:
        'Position approximative (± ${accuracyInMeters.round()} m) : vérifie le '
        'point sur la carte.',
    english:
        'Approximate location (± ${accuracyInMeters.round()} m): check the '
        'point on the map.',
  );

  static String get termsAcceptancePrefix =>
      localized(french: 'J\'accepte les ', english: 'I accept the ');
  static String get termsOfUseLinkLabel =>
      localized(french: 'conditions d\'utilisation', english: 'terms of use');
  static String get legalDocumentDraftNotice => localized(
    french:
        'Version provisoire : ce texte est en cours de rédaction et sera '
        'remplacé par la version définitive.',
    english:
        'Provisional version: this text is still being written and will be '
        'replaced by the final version.',
  );
  static String get signInFailedTitle =>
      localized(french: 'Connexion échouée', english: 'Login failed');

  // Catégories de quêtes
  static String get categoryHistory =>
      localized(french: 'Histoire', english: 'History');
  static String get categoryFood =>
      localized(french: 'Gastro', english: 'Food');
  static const categorySocial = 'Social';
  static String get categorySport =>
      localized(french: 'Sport', english: 'Sports');
  static const categoryNature = 'Nature';
  static const categoryCulture = 'Culture';
  static const categoryArt = 'Art';

  // Navigation
  static String get questsTab => localized(french: 'Quêtes', english: 'Quests');
  static String get mapTab => localized(french: 'Carte', english: 'Map');
  static String get profileTab =>
      localized(french: 'Profil', english: 'Profile');
  static const feedTitle = 'Feed';
  static String get feedComingSoon =>
      localized(french: 'Feed (à venir)', english: 'Feed (coming soon)');

  // Liste des quêtes
  static String get questListSearchHint => localized(
    french: 'Rechercher un lieu, une quête...',
    english: 'Search for a place or a quest...',
  );
  static String get questListLocationNeeded => localized(
    french: 'Activez la localisation sur la carte pour trier par distance.',
    english: 'Turn on location on the map to sort by distance.',
  );
  static String get questListEmpty =>
      localized(french: 'Aucune quête trouvée', english: 'No quests found');
  static const questSortDistance = '↓ Distance';
  static const questSortExperience = '↓ XP';
  static String get questSortAlphabetical =>
      localized(french: '↓ Alphabétique', english: '↓ Alphabetical');

  // Détail d'un parcours
  static String get tripQuestCompleted =>
      localized(french: 'Quête terminée', english: 'Quest completed');
  static String get tripQuestContinue =>
      localized(french: 'Continuer la quête', english: 'Continue quest');
  static String get tripQuestStart =>
      localized(french: 'Démarrer la quête', english: 'Start quest');

  // Profil : compte
  static String get profileSignOut =>
      localized(french: 'Se déconnecter', english: 'Log out');
  static String get profileSignOutError => localized(
    french: 'Impossible de se déconnecter. Réessaie.',
    english: 'You couldn\'t be logged out. Try again.',
  );
  static String get profileLoadError => localized(
    french: 'Impossible de charger le profil du compte.',
    english: 'Your account profile couldn\'t be loaded.',
  );
  static String get profileNoAccount => localized(
    french: 'Aucun compte connecté.',
    english: 'No account logged in.',
  );
  static String get profileCountryProgress =>
      localized(french: 'Progression par pays', english: 'Progress by country');
  static String get profileBadges =>
      localized(french: 'Mes badges', english: 'My badges');
  static String get profileDefaultName =>
      localized(french: 'Mon profil', english: 'My profile');
  static String get profileDataUnavailable => localized(
    french: 'Données non disponibles pour le moment.',
    english: 'Data not available at the moment.',
  );

  // Autorisations du navigateur
  static String get permissionsIntroduction => localized(
    french:
        'Pour vivre pleinement vos quêtes,\nnous avons besoin de quelques '
        'accès.',
    english: 'To make the most of your quests,\nwe need a few permissions.',
  );
  static String get permissionsLocationTitle =>
      localized(french: 'Localisation', english: 'Location');
  static String get permissionsLocationDescription => localized(
    french: 'Pour valider vos quêtes et afficher les lieux autour de vous.',
    english: 'To validate your quests and show the places around you.',
  );
  static String get permissionsCameraTitle =>
      localized(french: 'Caméra', english: 'Camera');
  static String get permissionsCameraDescription => localized(
    french: 'Pour prendre des photos comme preuve lors de vos quêtes.',
    english: 'To take photos as proof during your quests.',
  );
  static const permissionsNotificationsTitle = 'Notifications';
  static String get permissionsNotificationsDescription => localized(
    french: 'Pour vous alerter des nouvelles quêtes disponibles près de vous.',
    english: 'To alert you to new quests available near you.',
  );
  static String get permissionsContinue =>
      localized(french: 'Continuer', english: 'Continue');

  // Authentification
  static const authEmailLabel = 'Email';
  static String get authEmailHint =>
      localized(french: 'exemple@email.com', english: 'example@email.com');
  static String get authPasswordLabel =>
      localized(french: 'Mot de passe', english: 'Password');
  static const authPasswordHint = '••••••••';
  static String get authConfirmPasswordLabel => localized(
    french: 'Confirmer le mot de passe',
    english: 'Confirm password',
  );
  static String get authNewPasswordLabel =>
      localized(french: 'Nouveau mot de passe', english: 'New password');
  static String get authFirstNameLabel =>
      localized(french: 'Prénom', english: 'First name');
  static String get authFirstNameHint =>
      localized(french: 'Jean', english: 'John');
  static String get authLastNameLabel =>
      localized(french: 'Nom', english: 'Last name');
  static String get authLastNameHint =>
      localized(french: 'Dupont', english: 'Smith');
  static String get authSignIn =>
      localized(french: 'Se connecter', english: 'Log in');
  static String get authCreateAccount =>
      localized(french: 'Créer un compte', english: 'Create an account');
  static String get authOr => localized(french: 'ou', english: 'or');
  static String get authContinueWithGoogle => localized(
    french: 'Continuer avec Google',
    english: 'Continue with Google',
  );
  static String get loginTitle => localized(
    french: 'Bienvenue sur\nTravelTrack',
    english: 'Welcome to\nTravelTrack',
  );
  static String get loginSubtitle => localized(
    french: 'Connecte-toi pour explorer le monde',
    english: 'Log in to explore the world',
  );
  static String get loginForgotPasswordLink => localized(
    french: 'Mot de passe oublié ?',
    english: 'Forgot your password?',
  );
  static String get loginNoAccount => localized(
    french: 'Tu n\'as pas de compte ?',
    english: 'Don\'t have an account?',
  );
  static String get registerSubtitle => localized(
    french: 'Rejoins-nous et commence l\'aventure',
    english: 'Join us and start the adventure',
  );
  static String get registerExistingAccount => localized(
    french: 'Tu as déjà un compte ?',
    english: 'Already have an account?',
  );
  static String get forgotPasswordTitle =>
      localized(french: 'Mot de passe oublié', english: 'Forgot password');
  static String get forgotPasswordSubtitle => localized(
    french: 'Saisis ton email pour recevoir un lien de réinitialisation',
    english: 'Enter your email to receive a reset link',
  );
  static String get forgotPasswordSubmit =>
      localized(french: 'Envoyer le lien', english: 'Send link');
  static String get forgotPasswordRemembered =>
      localized(french: 'Tu t\'en souviens ?', english: 'Remembered it?');
  static String get resetPasswordSubtitle => localized(
    french: 'Choisis le mot de passe de ton compte',
    english: 'Choose the password for your account',
  );
  static String get resetPasswordSubmit =>
      localized(french: 'Enregistrer', english: 'Save');
  static String get authEmailRequired => localized(
    french: 'Saisis ton adresse email.',
    english: 'Enter your email address.',
  );
  static String get authEmailInvalid => localized(
    french: 'Cette adresse email n\'est pas valide.',
    english: 'This email address is not valid.',
  );
  static String get authPasswordRequired => localized(
    french: 'Saisis ton mot de passe.',
    english: 'Enter your password.',
  );
  static String get authPasswordMismatch => localized(
    french: 'Les mots de passe ne correspondent pas.',
    english: 'The passwords do not match.',
  );
  static String get authAccountCreated => localized(
    french:
        'Compte créé ! Confirme ton adresse grâce au lien reçu par email, '
        'puis connecte-toi.',
    english:
        'Account created! Confirm your address using the link sent by '
        'email, then log in.',
  );
  static String get authResetEmailSent => localized(
    french:
        'Si un compte existe pour cette adresse, un lien de '
        'réinitialisation vient de lui être envoyé.',
    english:
        'If an account exists for this address, a reset link has just been '
        'sent to it.',
  );
  static String get authPageOpenError => localized(
    french: 'Impossible d\'ouvrir la page de connexion.',
    english: 'The login page couldn\'t be opened.',
  );
  static String get authLinkInvalid => localized(
    french: 'Ce lien est invalide ou a expiré. Réessaie.',
    english: 'This link is invalid or has expired. Try again.',
  );
  static String get authEmailAlreadyUsed => localized(
    french: 'Adresse mail déjà utilisée.',
    english: 'Email address already in use.',
  );
  static String get authInvalidCredentials => localized(
    french: 'Email ou mot de passe incorrect.',
    english: 'Incorrect email or password.',
  );
  static String get authEmailNotConfirmed => localized(
    french: 'Confirme ton adresse email avant de te connecter.',
    english: 'Confirm your email address before logging in.',
  );
  static String get authUnexpectedError => localized(
    french: 'Une erreur inattendue est survenue. Réessaie.',
    english: 'An unexpected error occurred. Try again.',
  );
  static String authPasswordTooShort(int minimumLength) => localized(
    french: 'Le mot de passe doit contenir au moins $minimumLength caractères.',
    english: 'The password must be at least $minimumLength characters long.',
  );
}
