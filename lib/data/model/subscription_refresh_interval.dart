/// The saved interval between automatic subscription refreshes.
enum SubscriptionRefreshInterval {
  /// Refresh every hour.
  hourly('hourly', Duration(hours: 1)),

  /// Refresh every six hours.
  everySixHours('six_hours', Duration(hours: 6)),

  /// Refresh every 24 hours.
  daily('daily', Duration(hours: 24)),

  /// Refresh only on request.
  never('never', null);

  /// The stable value stored in preferences.
  final String preferenceValue;

  /// The time between automatic refreshes, or null if they are off.
  final Duration? duration;

  const SubscriptionRefreshInterval(this.preferenceValue, this.duration);
}
