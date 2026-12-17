import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/server_data.dart';

/// Identifies a temporary endpoint override across native calls and completion.
/// A newer command invalidates this instance, even for the same server.
final class VpnEndpointAttempt {
  /// Server whose local settings are read again before starting.
  final String serverId;

  /// Requested endpoint without local settings.
  final ServerData endpoint;

  /// Working endpoint at admission, if the session was connected.
  final ServerData? previousEndpoint;

  /// Whether a native error should be shown to the user.
  final bool isUserConnection;

  /// Captures the session before any stop is submitted.
  const VpnEndpointAttempt({
    required this.serverId,
    required this.endpoint,
    this.previousEndpoint,
    this.isUserConnection = false,
  });
}

/// Native progress for an override. Terminal results hold settings synchronization
/// until the owner publishes the new configuration or requests another start.
typedef VpnEndpointConnectionProgress = ({VpnEndpointAttempt attempt, VpnEndpointStage stage});

/// Progress of a temporary connection in the VPN queue.
enum VpnEndpointStage {
  /// Waiting for an earlier operation or a stop.
  preparing,

  /// Waiting for the start reply and native status.
  starting,

  /// The target server connected.
  connected,

  /// The submitted start failed.
  failed,

  /// The original session could not be stopped.
  stopFailed,
}

/// Submits a replacement, joins an existing attempt or requests a fresh storage read.
typedef ReplaceActiveVpnEndpoint = void Function({
  required String serverId,
  required ServerData endpoint,
  required ValueChanged<VpnEndpointAttempt> onAccepted,
  required VoidCallback onRetry,
  required VoidCallback onSkipped,
  required VoidCallback onFailed,
});
