import 'package:trusttunnel/data/datasources/locale_settings_datasource.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

/// Provides locale selection access.
abstract class LocaleRepository {
  /// Returns the stored locale selection.
  Future<LocaleType> getSelectedLocaleType();

  /// Stores [localeType] as the selected locale.
  Future<void> setSelectedLocaleType(LocaleType localeType);
}

class LocaleRepositoryImpl implements LocaleRepository {
  final LocaleSettingsDataSource _settingsDataSource;

  LocaleRepositoryImpl({
    required this._settingsDataSource,
  });

  @override
  Future<LocaleType> getSelectedLocaleType() => _settingsDataSource.getSelectedLocaleType();

  @override
  Future<void> setSelectedLocaleType(LocaleType localeType) => _settingsDataSource.setSelectedLocaleType(localeType);
}
