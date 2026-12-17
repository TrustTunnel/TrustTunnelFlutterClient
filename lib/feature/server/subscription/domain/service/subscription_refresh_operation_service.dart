import 'package:adguard_logger/adguard_logger.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/model/subscription_snapshot.dart';
import 'package:trusttunnel/data/repository/saved_subscription_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';

/// Fetches and stores subscriptions without depending on application UI or VPN state.
final class SubscriptionRefreshOperationService {
  final SavedSubscriptionRepository _servers;
  final SubscriptionRepository _subscriptions;

  /// Creates an operation over the subscription SDK and saved servers.
  const SubscriptionRefreshOperationService({
    required this._servers,
    required this._subscriptions,
  });

  /// Fetches [serverId] if permitted by its schedule and [reason].
  ///
  /// Evaluates [shouldDeferEndpointReplacement] before writing to determine whether the endpoint
  /// can replace the primary configuration immediately.
  Future<SubscriptionRefreshResult> run({
    required String serverId,
    required SubscriptionRefreshInterval interval,
    required SubscriptionRefreshReason reason,
    required bool Function() shouldDeferEndpointReplacement,
  }) async {
    final snapshot = await _servers.getSubscription(serverId);
    if (snapshot == null) {
      return SubscriptionRefreshResult.skipped;
    }
    final now = DateTime.now().toUtc();
    final due = snapshot.schedule.nextRefreshAt(
      now: now,
      lastFetchedAt: snapshot.server.serverData.subscriptionLastFetchedAt,
      interval: interval,
      reason: reason,
    );
    if (due == null || due.isAfter(now)) {
      return SubscriptionRefreshResult.skipped;
    }

    final ServerData fetched;
    try {
      fetched = await _subscriptions.refresh(snapshot.serverDataWithLatestEndpoint);
    } on SubscriptionRefreshException catch (error, stackTrace) {
      await _recordSubscriptionRefreshFailure(snapshot: snapshot, interval: interval, code: error.code);
      logger.logWarning(
        'Subscription fetch for server $serverId (${reason.name}) failed: ${error.code.sdkCode}',
        stackTrace: stackTrace,
      );

      return SubscriptionRefreshResult.failed;
    }

    return _servers.saveRefreshedSubscription(
      original: snapshot,
      fetched: fetched,
      shouldDeferEndpointReplacement: shouldDeferEndpointReplacement,
    );
  }

  Future<void> _recordSubscriptionRefreshFailure({
    required SubscriptionSnapshot snapshot,
    required SubscriptionRefreshInterval interval,
    required SubscriptionErrorCode code,
  }) async {
    if (interval.duration == null) {
      return;
    }
    // A manual request bypasses the deadline but its failure still counts.
    final currentInterval = await _subscriptions.getRefreshInterval();
    if (currentInterval != interval) {
      return;
    }
    final schedule = snapshot.schedule.withFailure(now: DateTime.now().toUtc(), interval: interval, error: code);
    await _servers.saveSubscriptionFailure(snapshot, schedule);
  }
}
