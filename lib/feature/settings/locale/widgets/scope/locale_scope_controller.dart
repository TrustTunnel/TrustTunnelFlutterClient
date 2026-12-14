import 'dart:ui';

import 'package:trusttunnel/data/model/locale_type.dart';

/// Locale state exposed by [LocaleScope] to descendant widgets.
abstract class LocaleScopeController {
  /// The locale passed to `MaterialApp.locale`.
  ///
  /// The scope sits above `MaterialApp`, so it is the only place that knows
  /// the selected locale before `Localizations` exists. Widgets below
  /// `MaterialApp` must read the resolved locale with
  /// `Localizations.localeOf(context)` instead.
  abstract final Locale locale;

  /// Requests a locale change.
  abstract final void Function(LocaleType localeType) setLocale;

  /// Locale options available for selection, with [LocaleType.system] first.
  abstract final List<LocaleType> locales;

  /// Native name shown for [LocaleType.system].
  abstract final String systemLocaleName;

  /// The selected locale option.
  abstract final LocaleType pickedLocale;

  /// Whether the device locale is one of the locales supported by the app.
  ///
  /// When `false`, [LocaleType.system] falls back to the default app locale.
  abstract final bool isSystemLocaleSupported;
}
