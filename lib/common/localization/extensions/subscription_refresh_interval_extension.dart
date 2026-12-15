import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

/// Localized labels for automatic subscription refresh intervals.
extension SubscriptionRefreshIntervalLocalizationExtension on SubscriptionRefreshInterval {
  /// Returns the interval label in the locale of [context].
  String label(BuildContext context) => switch (this) {
    SubscriptionRefreshInterval.hourly => context.ln.subscriptionIntervalHourly,
    SubscriptionRefreshInterval.everySixHours => context.ln.subscriptionIntervalSixHours,
    SubscriptionRefreshInterval.daily => context.ln.subscriptionIntervalDaily,
    SubscriptionRefreshInterval.never => context.ln.subscriptionIntervalNever,
  };
}
