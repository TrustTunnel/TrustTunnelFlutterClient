import 'package:trusttunnel/data/datasources/kill_switch_settings_datasource.dart';

/// Reads and saves the global Kill Switch preference.
abstract interface class KillSwitchSettingsRepository {
  /// Whether Kill Switch is enabled. Defaults to true before the first write.
  bool get enabled;

  /// Saves [enabled]. The returned future fails if storage rejects the write.
  Future<void> setEnabled(bool enabled);
}

/// Persists Kill Switch settings through a local data source.
final class KillSwitchSettingsRepositoryImpl implements KillSwitchSettingsRepository {
  final KillSwitchSettingsDataSource _dataSource;

  KillSwitchSettingsRepositoryImpl({required this._dataSource});

  @override
  bool get enabled => _dataSource.enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    final saved = await _dataSource.setEnabled(enabled);
    if (!saved) {
      throw StateError('Failed to save the Kill Switch setting.');
    }
  }
}
