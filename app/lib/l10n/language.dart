/// Languages the app is translated into. [nativeName] is always shown in the
/// language itself, so people can find their own language in any UI language.
enum AppLanguage {
  nl('Nederlands'),
  de('Deutsch'),
  en('English'),
  fr('Français'),
  da('Dansk'),
  sv('Svenska'),
  // Bokmål; Nynorsk devices ('nn') get this too, so the label says so.
  nb('Norsk bokmål'),
  fi('Suomi'),
  et('Eesti'),
  lt('Lietuvių'),
  pl('Polski'),
  cs('Čeština'),
  hu('Magyar'),
  it('Italiano'),
  es('Español'),
  pt('Português'),
  el('Ελληνικά'),
  ro('Română'),
  ja('日本語'),
  // Added after the original languages, so the index-based tables (country
  // names) keep their columns: new languages go at the end, never in between.
  ptBR('Português (Brasil)', 'pt', 'BR'),
  tr('Türkçe'),
  ar('العربية'),
  he('עברית');

  const AppLanguage(this.nativeName, [this._code, this.countryCode]);
  final String nativeName;
  final String? _code;

  /// The region of a regional variant (ptBR: "BR"); null for the others.
  final String? countryCode;

  /// The ISO 639 code ("pt" for both Portuguese variants).
  String get languageCode => _code ?? name;

  /// The page name on the privacy site ("pt-BR" for Brazilian Portuguese).
  String get siteCode => this == AppLanguage.ptBR ? 'pt-BR' : languageCode;

  /// Written right to left (Arabic, Hebrew). Numbers stay in Western digits
  /// (0-9) in every language: Hebrew always uses them, and many Arabic apps
  /// (Gulf, Maghreb) do too. Eastern Arabic digits are not offered.
  bool get isRtl => this == AppLanguage.ar || this == AppLanguage.he;

  /// Device language (and region) to app language; anything untranslated
  /// gets English. Portuguese on a Brazilian phone ("pt-BR") gets Brazilian
  /// Portuguese, on any other phone that of Portugal.
  static AppLanguage fromCode(String languageCode, [String? countryCode]) =>
      tryFromCode(languageCode, countryCode) ??
      (_spanishRegional(languageCode) ? AppLanguage.es : AppLanguage.en);

  static bool _spanishRegional(String languageCode) =>
      const {'ca', 'eu', 'gl'}.contains(languageCode.toLowerCase());

  /// GROUP-AA (angle 266): the phone's languages in the user's own order
  /// (language code, region), see deviceLanguage in strings.dart: the
  /// first one the app is translated into. A phone on Swahili with French
  /// second gets French, as the widget already does (Android and iOS walk
  /// the same list); only when none is translated, English.
  static AppLanguage fromLocales(Iterable<(String, String?)> locales) {
    for (final (language, country) in locales) {
      final found = tryFromCode(language, country);
      if (found != null) return found;
    }
    // Catalan, Basque and Galician phones: Spanish, which their speakers
    // read, rather than English, but only when no listed language is
    // translated.
    for (final (language, _) in locales) {
      if (_spanishRegional(language)) return AppLanguage.es;
    }
    return AppLanguage.en;
  }

  /// As [fromCode], but null for a language the app is not translated into.
  static AppLanguage? tryFromCode(String languageCode,
          [String? countryCode]) =>
      switch (languageCode.toLowerCase()) {
        'pt' when countryCode?.toUpperCase() == 'BR' => AppLanguage.ptBR,
        // The enum name and the locale tag, as some callers pass them.
        'ptbr' || 'pt-br' || 'pt_br' => AppLanguage.ptBR,
        'nl' => AppLanguage.nl,
        'de' => AppLanguage.de,
        'fr' => AppLanguage.fr,
        'da' => AppLanguage.da,
        'sv' => AppLanguage.sv,
        'fi' => AppLanguage.fi,
        'et' => AppLanguage.et,
        'lt' => AppLanguage.lt,
        'pl' => AppLanguage.pl,
        'cs' => AppLanguage.cs,
        'hu' => AppLanguage.hu,
        'it' => AppLanguage.it,
        'es' => AppLanguage.es,
        'pt' => AppLanguage.pt,
        'el' => AppLanguage.el,
        'ro' => AppLanguage.ro,
        'ja' => AppLanguage.ja,
        'tr' => AppLanguage.tr,
        'ar' => AppLanguage.ar,
        // Old Android versions report Hebrew as "iw".
        'he' || 'iw' => AppLanguage.he,
        'nb' || 'no' || 'nn' => AppLanguage.nb,
        'en' => AppLanguage.en,
        _ => null,
      };
}
