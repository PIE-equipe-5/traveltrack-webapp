/// Langues dans lesquelles l'app est traduite.
enum AppLanguage {
  french('fr'),
  english('en');

  const AppLanguage(this.languageCode);

  /// Code ISO 639-1, tel que renvoyé par le navigateur.
  final String languageCode;

  /// Langue des textes affichés. Le français s'applique tant que `main.dart`
  /// n'a pas détecté celle du navigateur.
  static AppLanguage current = AppLanguage.french;

  /// Choisit la langue à partir des langues préférées du navigateur, de la plus
  /// à la moins souhaitée : la première que l'app connaît l'emporte.
  ///
  /// Sans langue connue (ex. un navigateur allemand), l'app passe en anglais.
  /// Sans aucune information, elle reste en français.
  static AppLanguage fromPreferredLanguageCodes(
    Iterable<String> preferredLanguageCodes,
  ) {
    if (preferredLanguageCodes.isEmpty) return AppLanguage.french;
    for (final preferredLanguageCode in preferredLanguageCodes) {
      for (final language in AppLanguage.values) {
        if (language.languageCode == preferredLanguageCode.toLowerCase()) {
          return language;
        }
      }
    }
    return AppLanguage.english;
  }
}

/// Renvoie la version de la langue courante. Les deux traductions sont
/// obligatoires : un oubli empêche la compilation.
T localized<T>({required T french, required T english}) =>
    switch (AppLanguage.current) {
      AppLanguage.french => french,
      AppLanguage.english => english,
    };
