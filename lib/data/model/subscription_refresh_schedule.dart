import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';

/// The persisted failure state of a subscription cycle.
final class SubscriptionRefreshSchedule {
  static const _retryDelay = Duration(minutes: 5);

  /// The interval in effect when the failure was recorded.
  final SubscriptionRefreshInterval? failureInterval;

  /// The start of the last failed automatic cycle, in UTC.
  final DateTime? cycleStartedAt;

  /// The time of the last failed attempt, in UTC.
  final DateTime? lastAttemptAt;

  /// The number of failures in the current cycle.
  final int failureCount;

  /// The category of the last failure.
  final SubscriptionErrorCode? lastError;

  /// Creates a schedule from the saved failure state.
  const SubscriptionRefreshSchedule({
    this.failureInterval,
    this.cycleStartedAt,
    this.lastAttemptAt,
    this.failureCount = 0,
    this.lastError,
  });

  /// Returns the next request time, or null when automatic fetching is disabled.
  DateTime? nextRefreshAt({
    required DateTime now,
    required DateTime? lastFetchedAt,
    required SubscriptionRefreshInterval interval,
    SubscriptionRefreshReason reason = SubscriptionRefreshReason.automatic,
  }) {
    if (reason == SubscriptionRefreshReason.manual) {
      return now;
    }
    final duration = interval.duration;
    if (duration == null) {
      return null;
    }
    final cycle = cycleStartedAt;
    final attempt = lastAttemptAt;
    final hasCurrentFailure = interval == failureInterval && cycle != null && attempt != null && !attempt.isAfter(now);
    if (!hasCurrentFailure) {
      if (lastFetchedAt == null || lastFetchedAt.isAfter(now.add(duration))) {
        return now;
      }

      return lastFetchedAt.add(duration);
    }

    final nextCycle = cycle.add(duration);
    final retryAt = attempt.add(_retryDelay);
    final mayRetry =
        lastError?.isRetryable == true && (failureCount == 1 || reason == SubscriptionRefreshReason.connection);

    return mayRetry && retryAt.isBefore(nextCycle) ? retryAt : nextCycle;
  }

  /// Returns the failure state after an unsuccessful request in this cycle.
  SubscriptionRefreshSchedule withFailure({
    required DateTime now,
    required SubscriptionRefreshInterval interval,
    required SubscriptionErrorCode error,
  }) {
    final duration = interval.duration;
    final cycle = cycleStartedAt;
    final startsCycle =
        duration == null ||
        interval != failureInterval ||
        cycle == null ||
        cycle.isAfter(now) ||
        !now.isBefore(cycle.add(duration));

    return SubscriptionRefreshSchedule(
      failureInterval: interval,
      cycleStartedAt: startsCycle ? now : cycle,
      lastAttemptAt: now,
      failureCount: startsCycle ? 1 : failureCount + 1,
      lastError: error,
    );
  }
}
