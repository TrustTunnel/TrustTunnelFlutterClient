/// A subscription failure that carries no request data or credentials.
sealed class SubscriptionException implements Exception {
  const SubscriptionException();
}

/// The server has no URL to use for a subscription refresh.
final class MissingSubscriptionUrlException extends SubscriptionException {
  const MissingSubscriptionUrlException();
}

/// The SDK did not return a usable subscription endpoint.
final class SubscriptionRefreshException extends SubscriptionException {
  const SubscriptionRefreshException();
}

/// The server added from a subscription could not be saved.
final class SubscriptionServerSaveException extends SubscriptionException {
  const SubscriptionServerSaveException();
}

/// The automatic refresh interval could not be saved.
final class SubscriptionRefreshIntervalSaveException extends SubscriptionException {
  const SubscriptionRefreshIntervalSaveException();
}
