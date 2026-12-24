import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_user_command.dart';

/// VPN operations available to the endpoint owner.
abstract interface class VpnEndpointScopeController implements Listenable {
  /// Whether exit has blocked further refreshes.
  bool get isExitProcessing;

  /// The session status before any presentation adjustments.
  VpnState get vpnState;

  /// The server associated with the current session, if known.
  String? get activeServerId;

  /// Whether the platform has yet to report the session on resume.
  bool get isReadingNativeVpnState;

  /// The connection awaiting an endpoint, if any.
  VpnUserCommand? get connectionAwaitingEndpoint;

  /// Current override, including terminal results awaiting publication.
  VpnEndpointConnectionProgress? get endpointConnectionProgress;

  /// Admits replacements in the native command queue.
  ReplaceActiveVpnEndpoint get replaceActiveServerEndpoint;

  /// Whether replacing the primary endpoint could affect a session.
  bool mayBeUsingServerEndpoint(String serverId);

  /// Delivers the saved endpoint, or null to use the primary configuration.
  void onConnectionEndpointLoaded(int requestId, ServerData? endpoint);

  /// Resumes settings synchronization after the endpoint result is saved.
  void releaseEndpointOverride(VpnEndpointAttempt attempt);

  /// Restarts the previous session if the attempt still owns the VPN.
  void restorePreviousEndpoint(VpnEndpointAttempt attempt);
}
