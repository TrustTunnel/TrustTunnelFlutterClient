import 'package:trusttunnel/data/model/locale_type.dart';

/// Persists the locale selected by the user.
abstract class LocaleSettingsDataSource {
  /// Returns the stored locale selection.
  ///
  /// Missing or unknown values resolve to [LocaleType.system].
  Future<LocaleType> getSelectedLocaleType();

  /// Stores [localeType] as the selected locale.
  Future<void> setSelectedLocaleType(LocaleType localeType);
}
