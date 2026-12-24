import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_exit_mode.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_native_operation.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_user_command.dart';

enum VpnExitStage {
  /// No stop is pending. Connections may still be blocked while the platform finishes exiting.
  idle,

  /// Exit was confirmed; submit stop once the current repository call finishes.
  stopRequested,

  /// Stop was submitted; wait for both its reply and native disconnection.
  waitingForDisconnection,
}

/// Internal data for preparing user commands and tracking submitted native operations.
@immutable
final class VpnOperationsProcessingInfo {
  /// Zero allows automatic launch; every connection request or cancellation advances it.
  final int requestId;

  /// Connection intention waiting for preparation or a free native operation slot.
  final VpnUserCommand? pendingUserCommand;

  /// An explicit disconnect must execute before a later connection.
  final bool stopRequired;

  /// Native events settle submitted starts independently of repository replies.
  final bool startSubmitted;

  /// Target server ID for a tracked Windows auto-start, or null.
  ///
  /// The plugin queues `Start` and can reply before the service starts connecting.
  /// The controller clears [pendingUserCommand] on that reply. This field keeps
  /// the target ID across an initial `Disconnected` event and counts the pending
  /// start as running work.
  ///
  /// It is cleared when a native stop is submitted, when another connection
  /// command is accepted, or when the service reports a non-`disconnected` state.
  final String? windowsAutoStartServerId;

  final bool lastStartFallIntoRecovery;

  /// A stop was submitted, but native disconnection is not yet confirmed.
  final bool stopSubmitted;

  /// Recheck saved settings once the current native operation finishes.
  final bool needsSynchronization;

  /// Distinguishes successful deletion from an initially unknown configuration.
  final bool configurationDeleted;

  final VpnExitStage exitStage;
  final VpnExitMode exitMode;

  /// The single repository mutation awaiting its reply; native events do not release this slot.
  final VpnNativeOperation? nativeOperation;

  /// Last configuration successfully handed to native code, regardless of connection outcome.
  final VpnConfiguration? configuration;

  /// One-shot status read on resume; newer native events or starts invalidate its result.
  final Future<VpnState>? nativeStateRequest;

  /// The endpoint override held until the caller releases it.
  final VpnEndpointConnectionProgress? endpointConnectionProgress;

  const VpnOperationsProcessingInfo({
    this.requestId = 0,
    this.pendingUserCommand,
    this.stopRequired = false,
    this.startSubmitted = false,
    this.windowsAutoStartServerId,
    this.lastStartFallIntoRecovery = false,
    this.stopSubmitted = false,
    this.needsSynchronization = true,
    this.configurationDeleted = false,
    this.exitStage = VpnExitStage.idle,
    this.exitMode = VpnExitMode.application,
    this.nativeOperation,
    this.configuration,
    this.nativeStateRequest,
    this.endpointConnectionProgress,
  });

  @override
  int get hashCode => Object.hashAll([
    requestId,
    pendingUserCommand,
    stopRequired,
    startSubmitted,
    windowsAutoStartServerId,
    lastStartFallIntoRecovery,
    stopSubmitted,
    needsSynchronization,
    configurationDeleted,
    exitStage,
    exitMode,
    nativeOperation,
    configuration,
    nativeStateRequest,
    endpointConnectionProgress,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VpnOperationsProcessingInfo &&
          requestId == other.requestId &&
          pendingUserCommand == other.pendingUserCommand &&
          stopRequired == other.stopRequired &&
          startSubmitted == other.startSubmitted &&
          windowsAutoStartServerId == other.windowsAutoStartServerId &&
          lastStartFallIntoRecovery == other.lastStartFallIntoRecovery &&
          stopSubmitted == other.stopSubmitted &&
          needsSynchronization == other.needsSynchronization &&
          configurationDeleted == other.configurationDeleted &&
          exitStage == other.exitStage &&
          exitMode == other.exitMode &&
          nativeOperation == other.nativeOperation &&
          configuration == other.configuration &&
          identical(nativeStateRequest, other.nativeStateRequest) &&
          endpointConnectionProgress == other.endpointConnectionProgress;

  @override
  String toString() =>
      'VpnOperationsProcessingInfo(request: $requestId, pending: $pendingUserCommand, nativeOperation: $nativeOperation, '
      'stopRequired: $stopRequired, start: $startSubmitted, stop: $stopSubmitted, '
      'sync: $needsSynchronization, exit: $exitStage, exitMode: $exitMode, configured: ${configuration != null}, '
      'deleted: $configurationDeleted, refreshing: ${nativeStateRequest != null})';

  /// Reuses the current user intent without repeating endpoint preparation.
  VpnOperationsProcessingInfo withPendingEndpointConnection(VpnEndpointAttempt attempt, ServerData endpoint) =>
      copyWith(
        endpointConnectionProgress: ValueData((attempt: attempt, stage: VpnEndpointStage.preparing)),
        pendingUserCommand: ValueData(
          VpnUserCommand(
            requestId: requestId,
            serverId: attempt.serverId,
            stage: VpnConnectionStage.preparing,
            endpointOverride: endpoint,
          ),
        ),
      );

  /// Begins tracking an explicit override or continues an existing replacement.
  VpnEndpointConnectionProgress? endpointProgressOnStart(VpnUserCommand command) {
    final endpoint = command.endpointOverride;
    if (endpoint == null) {
      return endpointConnectionProgress;
    }
    final attempt =
        endpointConnectionProgress?.attempt ??
        VpnEndpointAttempt(serverId: command.serverId, endpoint: endpoint, isUserConnection: true);

    return (attempt: attempt, stage: VpnEndpointStage.starting);
  }

  /// A failed call may still have reached native code. Keep submitted flags
  /// and discard only the command that actually failed.
  VpnOperationsProcessingInfo onNativeFailure({
    required VpnNativeOperation operation,
    required int failedRequestId,
    required bool exitStopFailed,
    required bool needsSynchronization,
  }) {
    final endpointProgress = endpointConnectionProgress;
    final stage = switch (operation) {
      VpnNativeOperation.stop => VpnEndpointStage.stopFailed,
      VpnNativeOperation.start when endpointProgress?.stage == VpnEndpointStage.starting => VpnEndpointStage.failed,
      _ => null,
    };

    return copyWith(
      nativeOperation: const ValueData(null),
      windowsAutoStartServerId: operation == VpnNativeOperation.start ? const ValueData(null) : null,
      pendingUserCommand: failedRequestId == requestId ? const ValueData(null) : null,
      needsSynchronization: needsSynchronization,
      exitStage: exitStopFailed ? VpnExitStage.idle : null,
      endpointConnectionProgress: endpointProgress != null && stage != null
          ? ValueData((attempt: endpointProgress.attempt, stage: stage))
          : null,
    );
  }

  VpnOperationsProcessingInfo copyWith({
    int? requestId,
    ValueData<VpnUserCommand>? pendingUserCommand,
    bool? stopRequired,
    bool? startSubmitted,
    ValueData<String>? windowsAutoStartServerId,
    bool? lastStartFallIntoRecovery,
    bool? stopSubmitted,
    bool? needsSynchronization,
    bool? configurationDeleted,
    VpnExitStage? exitStage,
    VpnExitMode? exitMode,
    ValueData<VpnNativeOperation>? nativeOperation,
    ValueData<VpnConfiguration>? configuration,
    ValueData<Future<VpnState>>? nativeStateRequest,
    ValueData<VpnEndpointConnectionProgress>? endpointConnectionProgress,
  }) => VpnOperationsProcessingInfo(
    requestId: requestId ?? this.requestId,
    pendingUserCommand: pendingUserCommand != null ? pendingUserCommand.value : this.pendingUserCommand,
    stopRequired: stopRequired ?? this.stopRequired,
    startSubmitted: startSubmitted ?? this.startSubmitted,
    windowsAutoStartServerId: windowsAutoStartServerId != null
        ? windowsAutoStartServerId.value
        : this.windowsAutoStartServerId,
    lastStartFallIntoRecovery: lastStartFallIntoRecovery ?? this.lastStartFallIntoRecovery,
    stopSubmitted: stopSubmitted ?? this.stopSubmitted,
    needsSynchronization: needsSynchronization ?? this.needsSynchronization,
    configurationDeleted: configurationDeleted ?? this.configurationDeleted,
    exitStage: exitStage ?? this.exitStage,
    exitMode: exitMode ?? this.exitMode,
    nativeOperation: nativeOperation != null ? nativeOperation.value : this.nativeOperation,
    configuration: configuration != null ? configuration.value : this.configuration,
    nativeStateRequest: nativeStateRequest != null ? nativeStateRequest.value : this.nativeStateRequest,
    endpointConnectionProgress: endpointConnectionProgress != null
        ? endpointConnectionProgress.value
        : this.endpointConnectionProgress,
  );
}
