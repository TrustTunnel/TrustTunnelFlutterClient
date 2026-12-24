import 'package:trusttunnel/data/datasources/kill_switch_settings_datasource.dart';

/// Reads and saves the global Kill Switch preference.
abstract interface class KillSwitchSettingsRepository {
  /// Returns the saved setting, or true if no value has been stored.
  Future<bool> isEnabled();

  Future<void> setEnabled(bool enabled);
}

/// Persists Kill Switch settings through a local data source.
final class KillSwitchSettingsRepositoryImpl implements KillSwitchSettingsRepository {
  final KillSwitchSettingsDataSource _dataSource;

  KillSwitchSettingsRepositoryImpl({required this._dataSource});

  @override
  Future<bool> isEnabled() => _dataSource.isEnabled();

  @override
  Future<void> setEnabled(bool enabled) => _dataSource.setEnabled(enabled);
}
