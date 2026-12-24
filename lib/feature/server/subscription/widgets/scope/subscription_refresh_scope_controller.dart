import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';

/// The setting and commands available from the subscription refresh scope.
abstract interface class SubscriptionRefreshScopeController {
  /// The interval between automatic refreshes, or null while unavailable.
  SubscriptionRefreshInterval? get interval;

  /// Saves [interval] and calls [onError] if the save fails.
  void setInterval(SubscriptionRefreshInterval interval, {required VoidCallback onError});

  /// Refreshes [serverId] and delivers the result through [onCompleted].
  void refresh(String serverId, ValueChanged<SubscriptionRefreshResult> onCompleted);
}
