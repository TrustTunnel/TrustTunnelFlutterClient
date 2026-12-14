import 'package:shared_preferences/shared_preferences.dart';
import 'package:trusttunnel/data/datasources/kill_switch_settings_datasource.dart';

/// Stores the Kill Switch preference in the application's shared preferences.
final class KillSwitchSettingsDataSourceImpl implements KillSwitchSettingsDataSource {
  static const _enabledKey = 'kill_switch_enabled';

  final SharedPreferences _preferences;

  KillSwitchSettingsDataSourceImpl({required this._preferences});

  @override
  bool get enabled => _preferences.getBool(_enabledKey) ?? true;

  @override
  Future<bool> setEnabled(bool enabled) async {
    bool saved = false;
    try {
      saved = await _preferences.setBool(_enabledKey, enabled);

      return saved;
    } finally {
      if (!saved) {
        // SharedPreferences updates its cache before confirming the write.
        await _preferences.reload();
      }
    }
  }
}
