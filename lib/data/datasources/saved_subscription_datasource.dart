import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_apply_resolution.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/model/subscription_refresh_schedule.dart';
import 'package:trusttunnel/data/model/subscription_snapshot.dart';

/// Persists subscription versions and refresh attempts alongside their servers.
abstract interface class SavedSubscriptionDataSource {
  /// Loads the saved subscription and its pending endpoint, if subscribed.
  Future<SubscriptionSnapshot?> getSubscription(String id);

  /// Lists the subscribed servers with their current refresh state.
  Future<List<SubscriptionSnapshot>> getSubscriptions();

  /// Atomically saves a fetch if [original] is still current.
  Future<SubscriptionRefreshResult> saveRefreshedSubscription({
    required SubscriptionSnapshot original,
    required ServerData fetched,
    required bool Function() shouldDeferEndpointReplacement,
  });

  /// Discards failures from an earlier use of this interval.
  Future<void> clearSubscriptionFailures(SubscriptionRefreshInterval interval);

  /// Records a failed fetch if [original] is still current.
  Future<void> saveSubscriptionFailure(SubscriptionSnapshot original, SubscriptionRefreshSchedule schedule);

  /// Persists the outcome of applying [endpoint] to this subscription.
  ///
  /// Returns false if the server or expected pending version is unavailable,
  /// or [canSaveEndpointResult] rejects the write after the current row is read.
  Future<bool> saveEndpointApplicationResult({
    required String id,
    required ServerData endpoint,
    required SubscriptionApplyResolution resolution,
    bool Function()? canSaveEndpointResult,
  });
}
