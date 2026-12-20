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
  static const questMission = 'Ta mission';
  static const questStart = 'Commencer la quête';
  static const questResume = 'Reprendre la quête';
  static const questStop = 'Arrêter la quête';
  static const questStopConfirmationTitle = 'Arrêter la quête ?';
  static const questStopConfirmationMessage =
      'Ta progression est conservée. Tu pourras reprendre cette quête plus tard.';
  static const questStopConfirm = 'Arrêter';
  static const questStopCancel = 'Continuer la quête';
  static const questPanelCollapse = 'Masquer la quête en cours';
  static const questPanelExpand = 'Afficher la quête en cours';
  static const nearbyQuestPanel = 'Quête à proximité';
  static const nearbyQuestPanelCollapse = 'Masquer la quête à proximité';
  static const nearbyQuestStart = 'Faire la quête';
  static const nearbyQuestDirections = 'Itinéraire vers la quête';
  static String nearbyQuestSummary(double distanceInMeters, int experience) =>
      '${questDistanceValue(distanceInMeters)} · +$experience XP';
  static const mapSearchHint = 'Rechercher une quête...';
  static const mapAllCategories = 'Toutes';
  static const mapQuestsLoadError = 'Impossible de charger les quêtes.';
  static const mapBackgroundLoadError = 'Impossible de charger le fond de carte.';
  static const mapLinkOpenError = 'Impossible d\'ouvrir le lien.';
  static const mapAttributionOpenMapTiles = '© OpenMapTiles';
  static const mapAttributionOpenStreetMap = '© OpenStreetMap';
  static const mapAttributionSeparator = ' · ';
  static const nearbyQuestPrevious = 'Quête précédente';
  static const nearbyQuestNext = 'Quête suivante';
  static String nearbyQuestPosition(int position, int count) =>
      '$position / $count';
  static const questValidateLocation = 'Valider ma position';
  static const questLocationUnavailable =
      'Active la localisation et attends une position avant de valider.';
  static const questSucceeded = 'Quête réussie !';
  static String questExperienceEarned(int experience) =>
      '+$experience XP gagnés';
  static const questFinish = 'Terminer';
  static const questFinishedBadge = 'Réussie';
  static const questHistoryLoadError = 'Impossible de charger tes quêtes réussies.';

  // Profil : progression
  static const profileFinishedQuests = 'Quêtes réussies';
  static const profileExperience = 'XP gagnés';
  static const profileStatUnknown = '—';
  static const profileQuestsTab = 'Quêtes';
  static const profilePhotosTab = 'Photos';
  static const profileLegalSection = 'Informations légales';
  static const legalTermsOfUseLink = 'Conditions d’utilisation';
  static const legalNoticeLink = 'Mentions légales';
  static const profileNoFinishedQuest =
      'Tu n’as pas encore réussi de quête. Lance-toi depuis la carte !';
  static const profilePhotosUnavailable =
      'Les photos de ton profil ne sont pas encore disponibles.';
  static String profileQuestFinishedOn(DateTime finishedAt) =>
      'Réussie le ${finishedAt.day.toString().padLeft(2, '0')}/'
      '${finishedAt.month.toString().padLeft(2, '0')}/${finishedAt.year}';
  static const questNoSteps = 'Rejoins le lieu de la quête.';
  static const questProgressError = 'Impossible de charger la progression.';
  static const questSessionExpired =
      'Ta session a expiré. Reconnecte-toi pour continuer.';
  static const questValidationError = 'Impossible de vérifier ta position.';
  static const questInvalidLocation = 'Position GPS invalide.';
  static const questNotFound = 'Quête introuvable.';
  static const questStepNotFound = 'Étape introuvable.';
  static const questStepOutOfOrder = 'Valide d’abord les étapes précédentes.';
  static const questStepRequired = 'Cette quête se valide étape par étape.';
  static const questLocationTooFar = 'Tu es trop loin du point de validation.';
  static const questDistance = 'Distance';
  static const questDistanceLoading = 'Localisation…';
  static const questDistanceUnavailable = 'Indisponible';
  static String questDistanceValue(double meters) => meters < 1000
      ? '${meters.round()} m'
      : '${(meters / 1000).toStringAsFixed(1)} km';
  static String questExperience(int experience) => '$experience XP';
  static const questSteps = 'Étapes';
  static const questGain = 'Gain';
  static const questRetry = 'Réessayer';
  static String questStepMarker(int number) => 'Étape $number';

  // Formulaire de création de quête
  static const addQuestScreenTitle = 'Ajouter une quête';
  static const questFormTitle = 'Titre *';
  static const questFormCategory = 'Catégorie *';
  static const questFormDescription = 'Description (facultatif)';
  static const questFormExperience = 'XP *';
  static const questFormImageUrl = 'URL de l’image (facultatif)';
  static const questFormAddress = 'Adresse de départ *';
  static const questFormLocationHelp =
      'Tape une adresse ou un lieu, puis vérifie le point sur la carte.';
  static const questFormLatitude = 'Latitude *';
  static const questFormLongitude = 'Longitude *';
  static const questFormRadius = 'Rayon de validation en mètres *';
  static const questFormRequired = 'Ce champ est obligatoire.';
  static String questFormCoordinateRange(double minimum, double maximum) =>
      'Saisis un nombre entre $minimum et $maximum.';
  static String questFormIntegerRange(int minimum) =>
      'Saisis un entier entre $minimum et 2147483647.';
  static const questFormInvalidImageUrl =
      'Saisis une URL HTTP ou HTTPS valide.';
  static const questFormSaveError =
      'Impossible d’ajouter la quête. Vérifie tes droits et réessaie.';
  static const questFormSaved = 'Quête ajoutée avec succès.';
  static const questFormSaving = 'Enregistrement...';
  static const questFormSubmit = 'Ajouter la quête';
  static const questStepPlaceSearch = 'Rechercher un lieu (facultatif)';

  // Choix d'un lieu (adresse, carte, position)
  static const addressSearchHint = 'Ex. 8 rue de Rivoli, Tour Eiffel…';
  static const addressSearchNoResult = 'Aucune adresse trouvée.';
  static const addressSearchError =
      'Recherche d’adresse indisponible. Place le point sur la carte.';
  static const locationPickerMapHint =
      'Appuie sur la carte pour placer ou déplacer le point.';
  static const locationPickerMapLabel = 'Carte pour placer le lieu';
  static const locationPickerUseMyLocation = 'Utiliser ma position';
  static const locationPickerUnavailable =
      'Position indisponible. Vérifie l’autorisation de localisation.';
  static String locationPickerApproximate(double accuracyInMeters) =>
      'Position approximative (± ${accuracyInMeters.round()} m) : vérifie le '
      'point sur la carte.';

  static const termsAcceptancePrefix = 'J\'accepte les ';
  static const termsOfUseLinkLabel = 'conditions d\'utilisation';
  static const legalDocumentDraftNotice =
      'Version provisoire : ce texte est en cours de rédaction et sera '
      'remplacé par la version définitive.';
  static const signInFailedTitle = 'Connexion échouée';
}
