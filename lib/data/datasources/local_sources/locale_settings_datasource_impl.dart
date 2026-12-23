import 'package:shared_preferences/shared_preferences.dart';
import 'package:trusttunnel/data/datasources/locale_settings_datasource.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

class LocaleSettingsDataSourceImpl implements LocaleSettingsDataSource {
  static const _localeKey = 'selected_locale';

  final SharedPreferences _preferences;

  LocaleSettingsDataSourceImpl({required this._preferences});

  @override
  Future<LocaleType> getSelectedLocaleType() async => LocaleType.fromName(_preferences.getString(_localeKey));

  @override
  Future<void> setSelectedLocaleType(LocaleType localeType) => _preferences.setString(_localeKey, localeType.name);
}
