import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_refresh_schedule.dart';

/// A subscribed server and its saved refresh and application state.
final class SubscriptionSnapshot {
  /// The primary configuration.
  final Server server;

  /// The latest endpoint awaiting application, including credentials.
  final ServerData? pendingEndpoint;

  /// Whether this endpoint has already failed to replace an active session.
  final bool pendingEndpointApplyFailed;

  /// The persisted failure state used for scheduling.
  final SubscriptionRefreshSchedule schedule;

  /// Creates a snapshot of the current subscription state.
  const SubscriptionSnapshot({
    required this.server,
    required this.pendingEndpoint,
    required this.pendingEndpointApplyFailed,
    required this.schedule,
  });

  ServerData get _latestEndpoint => pendingEndpoint ?? server.serverData.subscriptionEndpoint;

  /// Combines the latest subscription version with the saved local settings.
  ServerData get serverDataWithLatestEndpoint {
    final endpoint = pendingEndpoint;

    return endpoint == null ? server.serverData : server.serverData.withSubscriptionEndpoint(endpoint);
  }

  /// Whether the URL, fetch time and latest endpoint still match [other].
  ///
  /// Promoting a pending endpoint or editing local settings does not invalidate a fetch.
  bool hasSameSubscriptionVersion(SubscriptionSnapshot other) {
    final ServerData current = server.serverData;
    final ServerData previous = other.server.serverData;

    return current.subscriptionUrl == previous.subscriptionUrl &&
        current.subscriptionLastFetchedAt == previous.subscriptionLastFetchedAt &&
        _latestEndpoint == other._latestEndpoint;
  }

  /// Whether the primary endpoint matches the subscription configuration.
  bool hasPrimaryEndpoint(ServerData endpoint) => server.serverData.subscriptionEndpoint == endpoint;
}
