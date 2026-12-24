import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';

/// A queued or running refresh and the callbacks sharing its result.
final class SubscriptionRefreshRequest {
  /// The priority and scheduling policy of this request.
  final SubscriptionRefreshReason reason;

  /// Whether the request has already started.
  final bool running;

  /// Callbacks awaiting completion.
  final List<ValueChanged<SubscriptionRefreshResult>> onRefreshCompleted;

  /// Whether a user requested manual application of the fetched endpoint.
  final bool manualRequested;

  /// Connection callbacks waiting for the fetch and persistence only.
  final List<ValueChanged<SubscriptionRefreshResult>> onSubscriptionFetched;

  /// Creates a refresh request.
  const SubscriptionRefreshRequest({
    required this.reason,
    required this.onRefreshCompleted,
    required this.onSubscriptionFetched,
    required this.manualRequested,
    this.running = false,
  });

  @override
  int get hashCode => Object.hashAll([
    reason,
    running,
    manualRequested,
    Object.hashAll(onRefreshCompleted),
    Object.hashAll(onSubscriptionFetched),
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionRefreshRequest &&
          reason == other.reason &&
          running == other.running &&
          manualRequested == other.manualRequested &&
          listEquals(onRefreshCompleted, other.onRefreshCompleted) &&
          listEquals(onSubscriptionFetched, other.onSubscriptionFetched);
}
