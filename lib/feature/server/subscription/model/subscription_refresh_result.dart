/// The result of refreshing a saved subscription.
enum SubscriptionRefreshResult {
  /// The endpoint changed and the app saved the new data.
  updated,

  /// The endpoint stayed the same and the app saved the new refresh time.
  unchanged,

  /// The refresh failed and the saved data remains current.
  failed,
}
