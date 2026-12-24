import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';

/// Commands available to the refresh scope after a fetch or lifecycle change.
abstract interface class SubscriptionApplyScopeController {
  /// Rechecks all pending versions in storage.
  void applyPendingSubscriptionEndpoints();

  /// Publishes an inactive server before connection preparation continues.
  void promotePendingEndpointBeforeConnection(
    String serverId, {
    required VoidCallback onPrepared,
    required VoidCallback onError,
  });

  /// Applies the saved endpoint, retrying a previous failure only for a manual refresh.
  void applyPendingEndpoint({
    required String serverId,
    required bool manual,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  });
}
