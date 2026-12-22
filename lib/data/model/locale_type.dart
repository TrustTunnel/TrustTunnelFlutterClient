import 'dart:ui';

/// Locale options supported by the application.
///
/// [LocaleType.system] follows the device locale; the rest are explicit
/// user-selectable locales with fixed native names.
enum LocaleType {
  /// Follows the device locale, falling back to the default app locale.
  system(null, null),
  en(Locale('en'), 'English'),
  de(Locale('de'), 'Deutsch'),
  es(Locale('es'), 'Español'),
  fr(Locale('fr'), 'Français'),
  tr(Locale('tr'), 'Türkçe'),
  ru(Locale('ru'), 'Русский'),
  zhCn(Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN'), '简体中文'),
  zhTw(Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'), '繁體中文'),
  ja(Locale('ja'), '日本語'),
  id(Locale('id'), 'Bahasa Indonesia'),
  da(Locale('da'), 'Dansk'),
  gaIe(Locale.fromSubtags(languageCode: 'ga', countryCode: 'IE'), 'Gaeilge'),
  it(Locale('it'), 'Italiano'),
  nl(Locale('nl'), 'Nederlands'),
  pl(Locale('pl'), 'Polski'),
  sk(Locale('sk'), 'Slovenčina'),
  fi(Locale('fi'), 'Suomi'),
  bg(Locale('bg'), 'Български');

  /// Flutter locale represented by this option, or `null` for [LocaleType.system].
  final Locale? value;

  /// Native name of this option, or `null` for [LocaleType.system].
  final String? nativeName;

  const LocaleType(this.value, this.nativeName);

  /// Returns the locale option stored under [name].
  ///
  /// Unknown or missing values resolve to [LocaleType.system].
  factory LocaleType.fromName(String? name) => values.firstWhere(
    (localeType) => localeType.name == name,
    orElse: () => LocaleType.system,
  );

  /// Returns the option matching [locale], or `null` when none matches.
  ///
  /// Chinese variants are matched by an explicit script first, then by region.
  static LocaleType? fromLocale(Locale locale) {
    if (locale.languageCode == 'zh') {
      final isTraditional = switch (locale.scriptCode) {
        'Hant' => true,
        'Hans' => false,
        _ => const {'TW', 'HK', 'MO'}.contains(locale.countryCode),
      };

      return isTraditional ? LocaleType.zhTw : LocaleType.zhCn;
    }

    for (final localeType in values) {
      if (localeType.value?.languageCode == locale.languageCode) {
        return localeType;
      }
    }

    return null;
  }
}
