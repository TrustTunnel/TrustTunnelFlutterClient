import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:trusttunnel/common/localization/generated/l10n.dart';

final class Localization {
  static const _delegate = AppLocalizations.delegate;

  const Localization._();

  /// List of supported locales.
  static List<Locale> get supportedLocales => _delegate.supportedLocales;

  /// List of localization delegates.
  static List<LocalizationsDelegate<void>> get localizationDelegates => [
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    _delegate,
  ];

  /// Context-free translations.
  static AppLocalizations get ln => AppLocalizations.current;

  /// Obtain [AppLocalizations] instance from [BuildContext].
  static AppLocalizations of(BuildContext context) => AppLocalizations.of(context);
}

extension LocalizationContext on BuildContext {
  AppLocalizations get ln => Localization.of(this);
}
