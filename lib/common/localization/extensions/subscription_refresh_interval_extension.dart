import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

/// Localized labels for automatic subscription refresh intervals.
extension SubscriptionRefreshIntervalLocalizationExtension on SubscriptionRefreshInterval {
  /// Returns the interval label in the locale of [context].
  String label(BuildContext context) => switch (this) {
    SubscriptionRefreshInterval.hourly => context.ln.subscriptionIntervalHourly(1),
    SubscriptionRefreshInterval.everySixHours => context.ln.subscriptionIntervalHourly(6),
    SubscriptionRefreshInterval.daily => context.ln.subscriptionIntervalHourly(24),
    SubscriptionRefreshInterval.never => context.ln.subscriptionIntervalNever,
  };
}
