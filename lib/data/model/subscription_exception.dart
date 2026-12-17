import 'package:trusttunnel/data/model/subscription_error_code.dart';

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
  /// The SDK failure category, when available.
  final SubscriptionErrorCode code;

  /// Creates a failure without carrying the request or native error message.
  const SubscriptionRefreshException({this.code = SubscriptionErrorCode.unknown});
}

/// The server added from a subscription could not be saved.
final class SubscriptionServerSaveException extends SubscriptionException {
  const SubscriptionServerSaveException();
}

/// The automatic refresh interval could not be saved.
final class SubscriptionRefreshIntervalSaveException extends SubscriptionException {
  const SubscriptionRefreshIntervalSaveException();
}

/// A saved change could not be loaded into the server list.
final class SubscriptionPublicationException extends SubscriptionException {
  const SubscriptionPublicationException();
}

/// A database operation failed without exposing bound parameters to observers.
final class SubscriptionStorageException extends SubscriptionException {
  const SubscriptionStorageException();
}
