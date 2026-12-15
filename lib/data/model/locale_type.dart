import 'dart:ui';

/// Locale options supported by the application.
///
/// [LocaleType.system] follows the device locale; the rest are explicit
/// user-selectable locales with fixed native names.
enum LocaleType {
  /// Follows the device locale, falling back to the default app locale.
  system(null, null),
  en(Locale('en'), 'English'),
  ru(Locale('ru'), 'Русский'),
  tr(Locale('tr'), 'Türkçe'),
  de(Locale('de'), 'Deutsch'),
  fr(Locale('fr'), 'Français'),
  es(Locale('es'), 'Español'),
  zhCn(Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN'), '简体中文'),
  zhTw(Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'), '繁體中文'),
  ja(Locale('ja'), '日本語');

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
