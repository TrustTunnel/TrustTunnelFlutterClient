/// Determines which scheduling restrictions apply to a subscription fetch.
enum SubscriptionRefreshReason {
  /// Runs when the normal cycle or automatic retry is due.
  automatic,

  /// Runs at the user's request regardless of the schedule.
  manual,

  /// Prepares a user connection, with a limited retry of temporary failures.
  connection,
}
