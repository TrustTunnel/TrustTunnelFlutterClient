/// Describes how to settle a saved pending subscription endpoint.
enum SubscriptionApplyResolution {
  /// Promotes the endpoint if it is still the pending version.
  promotePending,

  /// Persists the connected endpoint and preserves any newer pending version.
  confirmConnected,

  /// Retains the expected pending endpoint and records that applying it failed.
  markFailed,
}
