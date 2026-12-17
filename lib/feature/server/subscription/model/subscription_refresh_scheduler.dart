import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_request.dart';

/// Selects subscription refreshes by priority and limits concurrent requests.
final class SubscriptionRefreshSchedulerData {
  /// Maximum number of parallel fetches across all reasons.
  final int maxConcurrentRefreshes;

  /// Limits automatic work to reserve capacity for interactive requests.
  final int maxAutomaticRefreshes;

  /// Delay before retrying a storage or scheduling failure.
  final Duration retryDelay;

  /// Maximum time between checks for system clock changes.
  final Duration clockCheckInterval;

  /// Fetch reasons in descending priority, each listed once.
  final List<SubscriptionRefreshReason> priority;

  /// Defaults to three automatic fetches, with a fourth slot for interactive work.
  const SubscriptionRefreshSchedulerData({
    this.maxConcurrentRefreshes = 4,
    this.maxAutomaticRefreshes = 3,
    this.retryDelay = const Duration(minutes: 5),
    this.clockCheckInterval = const Duration(minutes: 5),
    this.priority = const [
      SubscriptionRefreshReason.connection,
      SubscriptionRefreshReason.manual,
      SubscriptionRefreshReason.automatic,
    ],
  }) : assert(maxConcurrentRefreshes > 0),
       assert(maxAutomaticRefreshes > 0 && maxAutomaticRefreshes <= maxConcurrentRefreshes);

  /// A queued request may gain priority. A running request keeps its original slot.
  SubscriptionRefreshReason selectRequestReason(
    SubscriptionRefreshRequest? current,
    SubscriptionRefreshReason incoming,
  ) {
    if (current == null) {
      return incoming;
    }
    if (current.running || priority.indexOf(current.reason) <= priority.indexOf(incoming)) {
      return current.reason;
    }

    return incoming;
  }

  /// Selects waiting requests in priority order and FIFO order within a reason.
  Iterable<MapEntry<String, SubscriptionRefreshRequest>> requestsToStart(
    Map<String, SubscriptionRefreshRequest> requests, {
    required bool waitingForStorage,
  }) sync* {
    int running = requests.values.where((request) => request.running).length;
    int automatic = requests.values
        .where((request) => request.running && request.reason == SubscriptionRefreshReason.automatic)
        .length;
    for (final reason in priority) {
      if (waitingForStorage && reason == SubscriptionRefreshReason.automatic) {
        continue;
      }
      for (final entry in requests.entries) {
        final request = entry.value;
        if (running >= maxConcurrentRefreshes) {
          return;
        }
        if (request.running || reason != request.reason) {
          continue;
        }
        if (reason == SubscriptionRefreshReason.automatic) {
          if (automatic >= maxAutomaticRefreshes) {
            continue;
          }
          automatic++;
        }
        running++;
        yield entry;
      }
    }
  }
}
