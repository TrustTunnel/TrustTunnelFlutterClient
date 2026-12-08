import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

/// Stores the interval for automatic subscription refreshes.
abstract interface class SubscriptionRefreshSettingsDataSource {
  /// The saved interval, or [SubscriptionRefreshInterval.daily] if no known value is stored.
  SubscriptionRefreshInterval get refreshInterval;

  /// Saves [interval] and returns whether storage accepted the write.
  Future<bool> setRefreshInterval(SubscriptionRefreshInterval interval);
}
