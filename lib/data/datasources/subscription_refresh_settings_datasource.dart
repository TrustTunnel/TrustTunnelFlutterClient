import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

/// Stores the interval for automatic subscription refreshes.
abstract interface class SubscriptionRefreshSettingsDataSource {
  /// Returns the saved interval, or [SubscriptionRefreshInterval.daily] if no known value is stored.
  Future<SubscriptionRefreshInterval> getRefreshInterval();

  /// Saves [interval] for automatic refreshes.
  ///
  /// Throws [SubscriptionRefreshIntervalSaveException] if the write fails.
  Future<void> setRefreshInterval(SubscriptionRefreshInterval interval);
}
