import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_lookup.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_exit_mode.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_native_operation.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_operations_processing_info.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_user_command.dart';

/// Public VPN status and internal operation processing data.
@immutable
final class VpnControllerState {
  /// Native status with connection transitions smoothed for all consumers.
  final VpnState vpnState;

  /// Server ID from a start that this controller submitted, if still tracked.
  final String? appStartedServerId;

  /// Saved server ID used to display and disconnect a VPN started outside this controller.
  final String? restoredServerId;

  /// Blocks new connections until the platform completes or cancels exit.
  final bool isExitProcessing;

  /// Operation details used to prepare connections and track native requests.
  final VpnOperationsProcessingInfo vpnOperationsProcessingInfo;

  const VpnControllerState({
    this.vpnState = VpnState.disconnected,
    this.appStartedServerId,
    this.restoredServerId,
    this.isExitProcessing = false,
    this.vpnOperationsProcessingInfo = const VpnOperationsProcessingInfo(),
  });

  /// VPN status exposed to the UI and tray. While a disconnected session prepares
  /// its endpoint, show connecting until the native start can take over.
  VpnState get displayedVpnState =>
      vpnState == VpnState.disconnected &&
          vpnOperationsProcessingInfo.pendingUserCommand?.endpointLookup == VpnEndpointLookup.waiting
      ? VpnState.connecting
      : vpnState;

  /// Whether a session runs, a start is submitted, or a Windows auto-start is
  /// queued in the service and not yet stopped.
  bool get isRunning =>
      vpnState != VpnState.disconnected ||
      vpnOperationsProcessingInfo.startSubmitted ||
      vpnOperationsProcessingInfo.windowsAutoStartServerId != null;

  /// Server ID for the current session or submitted start, if known.
  String? get activeServerId => appStartedServerId ?? restoredServerId;

  /// The command waiting for its endpoint, even when another server is still connected.
  VpnUserCommand? get connectionAwaitingEndpoint {
    final command = vpnOperationsProcessingInfo.pendingUserCommand;

    return command?.endpointLookup == VpnEndpointLookup.waiting ? command : null;
  }

  /// A resume request can discover a session started outside the application.
  bool get isReadingNativeVpnState => vpnOperationsProcessingInfo.nativeStateRequest != null;

  /// A start reply and the native state event may arrive in either order.
  VpnEndpointStage? get completedEndpointConnectionStage {
    final info = vpnOperationsProcessingInfo;
    final endpointProgress = info.endpointConnectionProgress;
    if (endpointProgress == null ||
        endpointProgress.stage != VpnEndpointStage.starting ||
        info.nativeOperation != null ||
        info.startSubmitted ||
        info.stopSubmitted) {
      return null;
    }

    return switch (vpnState) {
      VpnState.connecting => null,
      VpnState.connected => activeServerId == endpointProgress.attempt.serverId ? VpnEndpointStage.connected : null,
      VpnState.disconnected ||
      VpnState.waitingForRecovery ||
      VpnState.recovering ||
      VpnState.waitingForNetwork => VpnEndpointStage.failed,
    };
  }

  /// A native operation reply alone does not confirm native disconnection.
  bool get isDisconnectedForExit {
    final isDisconnectionConfirmed = !isRunning && !vpnOperationsProcessingInfo.stopSubmitted;

    return isDisconnectionConfirmed && vpnOperationsProcessingInfo.nativeOperation == null;
  }

  bool get shouldShowExitDialog {
    final isConnectingOrConnected = vpnState == VpnState.connected || vpnState == VpnState.connecting;

    return vpnOperationsProcessingInfo.startSubmitted || isConnectingOrConnected;
  }

  @override
  int get hashCode => Object.hashAll([
    vpnState,
    displayedVpnState,
    appStartedServerId,
    restoredServerId,
    isExitProcessing,
    vpnOperationsProcessingInfo,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VpnControllerState &&
          hasSamePublicState(other) &&
          vpnOperationsProcessingInfo == other.vpnOperationsProcessingInfo;

  @override
  String toString() =>
      'VpnControllerState(vpn: $vpnState, server: $activeServerId, '
      'exit: $isExitProcessing, vpnOperationsProcessingInfo: $vpnOperationsProcessingInfo)';

  /// Whether replacing the saved endpoint could affect a live or starting session.
  bool mayBeUsingServerEndpoint(String serverId) {
    final info = vpnOperationsProcessingInfo;
    final update = info.endpointConnectionProgress?.attempt;
    final command = info.pendingUserCommand;
    final startingWithPendingEndpoint = command?.serverId == serverId && command?.endpointOverride != null;
    if (startingWithPendingEndpoint || update?.serverId == serverId || info.nativeStateRequest != null) {
      return true;
    }
    final hasNativeWork = isRunning || info.stopSubmitted;
    final active = activeServerId ?? info.windowsAutoStartServerId;

    return hasNativeWork && (active == null || active == serverId);
  }

  /// Whether an override would compete with a different command or an unsettled stop.
  bool mustWaitBeforeReplacingEndpoint(String serverId) {
    final info = vpnOperationsProcessingInfo;
    final starting = info.nativeOperation == VpnNativeOperation.start;
    final command = info.pendingUserCommand;
    final competing =
        command != null &&
        (!starting || command.stage != VpnConnectionStage.readyToStart || command.serverId != serverId);

    return info.nativeStateRequest != null ||
        info.endpointConnectionProgress != null ||
        info.stopSubmitted ||
        info.stopRequired ||
        competing ||
        (info.nativeOperation != null && (!starting || !isRunning || activeServerId != serverId));
  }

  /// The controller filters notifications without excluding internal work from state equality.
  bool hasSamePublicState(VpnControllerState other) =>
      vpnState == other.vpnState &&
      displayedVpnState == other.displayedVpnState &&
      appStartedServerId == other.appStartedServerId &&
      restoredServerId == other.restoredServerId &&
      isExitProcessing == other.isExitProcessing;

  /// Settles native flags before the controller resolves a restored profile ID.
  VpnControllerState onNativeStateChanged(VpnState nativeState, {required bool isFromStateRequest}) {
    final info = vpnOperationsProcessingInfo;
    bool startSubmitted = info.startSubmitted;
    bool stopSubmitted = info.stopSubmitted;

    final isStopOperationPending = info.nativeOperation == VpnNativeOperation.stop;
    if (nativeState == VpnState.disconnected) {
      final completesPreviousStop = stopSubmitted && !isStopOperationPending;
      if (!completesPreviousStop) {
        startSubmitted = false;
      }
      stopSubmitted = false;
    } else if (!stopSubmitted || isStopOperationPending) {
      startSubmitted = false;
    }

    // A delayed previous stop must not overwrite the newer start's status.
    final shouldPreserveStartState = nativeState == VpnState.disconnected && startSubmitted;
    final nextState = shouldPreserveStartState ? vpnState : nativeState;
    final windowsAutoStartServerId = info.windowsAutoStartServerId;

    // The Windows service can report Disconnected before it processes Start.
    // Use the flags from before this update to keep the ID for the next event.
    final shouldClearWindowsAutoStartServerId =
        !isFromStateRequest && (nativeState != VpnState.disconnected || !info.startSubmitted || info.stopSubmitted);
    // The service can reach any running state without reporting Connecting first.
    final shouldUseWindowsAutoStartServerId =
        !isFromStateRequest &&
        nativeState != VpnState.disconnected &&
        appStartedServerId == null &&
        windowsAutoStartServerId != null;
    final ValueData<String>? connectedServerId;

    if (nextState == VpnState.disconnected) {
      connectedServerId = const ValueData(null);
    } else if (shouldUseWindowsAutoStartServerId) {
      connectedServerId = ValueData(windowsAutoStartServerId);
    } else {
      connectedServerId = null;
    }

    return copyWith(
      vpnState: nextState,
      appStartedServerId: connectedServerId,
      vpnOperationsProcessingInfo: info.copyWith(
        startSubmitted: startSubmitted,
        stopSubmitted: stopSubmitted,
        windowsAutoStartServerId: shouldClearWindowsAutoStartServerId ? const ValueData(null) : null,
        nativeStateRequest: const ValueData(null),
        needsSynchronization: true,
      ),
    );
  }

  /// Tracks a submitted start until the platform reports its result.
  ///
  /// Windows can report an initial disconnection before processing an automatic start.
  VpnControllerState onStartSubmitted({
    required String serverId,
    required VpnUserCommand command,
    required bool isWindowsAutoStart,
  }) => copyWith(
    vpnState: VpnState.connecting,
    appStartedServerId: ValueData(serverId),
    restoredServerId: const ValueData(null),
    vpnOperationsProcessingInfo: vpnOperationsProcessingInfo.copyWith(
      pendingUserCommand: ValueData(
        vpnOperationsProcessingInfo.pendingUserCommand?.copyWith(stage: VpnConnectionStage.readyToStart),
      ),
      endpointConnectionProgress: ValueData(vpnOperationsProcessingInfo.endpointProgressOnStart(command)),
      startSubmitted: true,
      windowsAutoStartServerId: ValueData(isWindowsAutoStart ? serverId : null),
      lastStartFallIntoRecovery: command.fallIntoRecovery,
      nativeStateRequest: const ValueData(null),
      needsSynchronization: false,
    ),
  );

  /// Blocks connections during exit. Only a desktop application exit requests a VPN stop.
  ///
  /// Without [mode], the system keeps control of the VPN and the exit stage stays unchanged.
  VpnControllerState onExitStarted({VpnExitMode? mode}) => copyWith(
    isExitProcessing: true,
    vpnOperationsProcessingInfo: vpnOperationsProcessingInfo.copyWith(
      exitMode: mode,
      exitStage: mode == VpnExitMode.application ? VpnExitStage.stopRequested : null,
    ),
  );

  /// Unlocks connections without resuming cancelled commands.
  /// Cancelling installation preserves an application stop that was already in progress.
  VpnControllerState onExitCancelled(VpnExitMode mode) {
    if (vpnOperationsProcessingInfo.exitMode == VpnExitMode.installation && mode != VpnExitMode.installation) {
      return this;
    }

    return copyWith(
      isExitProcessing: false,
      vpnOperationsProcessingInfo: vpnOperationsProcessingInfo.copyWith(
        exitMode: VpnExitMode.application,
        exitStage: mode == VpnExitMode.installation ? null : VpnExitStage.idle,
      ),
    );
  }

  VpnControllerState copyWith({
    VpnState? vpnState,
    ValueData<String>? appStartedServerId,
    ValueData<String>? restoredServerId,
    bool? isExitProcessing,
    VpnOperationsProcessingInfo? vpnOperationsProcessingInfo,
  }) => VpnControllerState(
    vpnState: vpnState ?? this.vpnState,
    appStartedServerId: appStartedServerId != null ? appStartedServerId.value : this.appStartedServerId,
    restoredServerId: restoredServerId != null ? restoredServerId.value : this.restoredServerId,
    isExitProcessing: isExitProcessing ?? this.isExitProcessing,
    vpnOperationsProcessingInfo: vpnOperationsProcessingInfo ?? this.vpnOperationsProcessingInfo,
  );
}
