import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_lookup.dart';

/// Preparation of one connection; its submitted native operation is tracked separately.
enum VpnConnectionStage {
  /// Persisting the selection and automatic launch target before preparing the connection.
  savingSelection,

  /// A previous stop operation completed while selection is still saving.
  /// Remember it so finishing the save does not submit the same stop again.
  savingSelectionAfterStop,

  /// Waiting for valid saved settings; an active session still needs stopping.
  preparing,

  /// No further stop is needed; start waits for saved settings and the native operation slot.
  readyToStart,
}

/// A pending connection command, separate from any native operation already submitted.
/// Settings synchronization uses the same preparation to restart a known active session.
@immutable
final class VpnUserCommand {
  final int requestId;
  final String serverId;
  final VpnConnectionStage stage;
  final bool fallIntoRecovery;
  final bool isFromAutomaticLaunch;

  /// Progress of the optional endpoint lookup.
  final VpnEndpointLookup endpointLookup;

  /// The prepared endpoint if promotion must wait for the active session.
  final ServerData? endpointOverride;

  const VpnUserCommand({
    required this.requestId,
    required this.serverId,
    required this.stage,
    this.fallIntoRecovery = false,
    this.isFromAutomaticLaunch = false,
    this.endpointLookup = VpnEndpointLookup.completed,
    this.endpointOverride,
  });

  bool get isSavingSelection =>
      stage == VpnConnectionStage.savingSelection || stage == VpnConnectionStage.savingSelectionAfterStop;

  @override
  int get hashCode => Object.hashAll([
    requestId,
    serverId,
    stage,
    fallIntoRecovery,
    isFromAutomaticLaunch,
    endpointLookup,
    endpointOverride,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VpnUserCommand &&
          requestId == other.requestId &&
          serverId == other.serverId &&
          stage == other.stage &&
          fallIntoRecovery == other.fallIntoRecovery &&
          isFromAutomaticLaunch == other.isFromAutomaticLaunch &&
          endpointLookup == other.endpointLookup &&
          endpointOverride == other.endpointOverride;

  @override
  String toString() => 'VpnUserCommand(id: $requestId, server: $serverId, stage: $stage)';

  /// Continues with the primary endpoint when the lookup returned null or timed out.
  VpnUserCommand onConnectionEndpointLoaded(ServerData? endpoint) => copyWith(
    endpointLookup: VpnEndpointLookup.completed,
    endpointOverride: endpoint,
  );

  VpnUserCommand onSelectionSaved() => copyWith(
    stage: switch (stage) {
      VpnConnectionStage.savingSelection => VpnConnectionStage.preparing,
      VpnConnectionStage.savingSelectionAfterStop => VpnConnectionStage.readyToStart,
      _ => stage,
    },
  );

  VpnUserCommand onStopCompleted() => copyWith(
    stage: switch (stage) {
      VpnConnectionStage.savingSelection => VpnConnectionStage.savingSelectionAfterStop,
      VpnConnectionStage.preparing => VpnConnectionStage.readyToStart,
      _ => stage,
    },
  );

  VpnUserCommand copyWith({
    VpnConnectionStage? stage,
    bool? fallIntoRecovery,
    VpnEndpointLookup? endpointLookup,
    ServerData? endpointOverride,
  }) => VpnUserCommand(
    requestId: requestId,
    serverId: serverId,
    stage: stage ?? this.stage,
    fallIntoRecovery: fallIntoRecovery ?? this.fallIntoRecovery,
    isFromAutomaticLaunch: isFromAutomaticLaunch,
    endpointLookup: endpointLookup ?? this.endpointLookup,
    endpointOverride: endpointOverride ?? this.endpointOverride,
  );
}
