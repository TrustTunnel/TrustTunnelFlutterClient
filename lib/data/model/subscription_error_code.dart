/// Stable failure categories reported by the subscription SDK.
enum SubscriptionErrorCode {
  /// The request failed at the transport layer.
  networkError('network_error'),

  /// The server returned a retryable error.
  serverError('server_error'),

  /// The SDK encountered an internal failure.
  internalError('internal_error'),

  /// The subscription rejected the supplied credentials.
  invalidCredentials('invalid_credentials'),

  /// The subscription URL is invalid.
  invalidUrl('invalid_url'),

  /// The subscription was disabled.
  subscriptionDisabled('subscription_disabled'),

  /// The subscription document is invalid.
  invalidDocument('invalid_document'),

  /// The document version is unsupported.
  unsupportedVersion('unsupported_version'),

  /// The merged endpoint is invalid.
  invalidConfig('invalid_config'),

  /// The endpoint has no subscription.
  noSubscription('no_subscription'),

  /// The failure has no recognized SDK code.
  unknown('unknown');

  /// Machine-readable code used by the platform API.
  final String sdkCode;

  const SubscriptionErrorCode(this.sdkCode);

  /// Whether the scheduler may retry this failure before the next cycle.
  bool get isRetryable => this == networkError || this == serverError || this == internalError;
}
