import 'package:shared_preferences/shared_preferences.dart';
import 'package:trusttunnel/data/datasources/subscription_refresh_settings_datasource.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

/// Stores the subscription refresh interval in shared preferences.
final class SubscriptionRefreshSettingsDataSourceImpl implements SubscriptionRefreshSettingsDataSource {
  static const _intervalKey = 'subscription_refresh_interval';

  final SharedPreferences _preferences;

  const SubscriptionRefreshSettingsDataSourceImpl({required this._preferences});

  @override
  Future<SubscriptionRefreshInterval> getRefreshInterval() async {
    final stored = _preferences.getString(_intervalKey);

    return SubscriptionRefreshInterval.values.firstWhere(
      (interval) => interval.preferenceValue == stored,
      orElse: () => SubscriptionRefreshInterval.daily,
    );
  }

  @override
  Future<void> setRefreshInterval(SubscriptionRefreshInterval interval) =>
      _preferences.setString(_intervalKey, interval.preferenceValue);
}
