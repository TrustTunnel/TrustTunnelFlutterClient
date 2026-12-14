import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/data/repository/vpn_repository.dart';
import 'package:trusttunnel/feature/vpn/controller/vpn_controller_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration_sources.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_exit_mode.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_native_operation.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_operations_processing_info.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_user_command.dart';

/// Coordinates user commands, saved settings and native VPN updates.
/// State transitions are smoothed, connection outcomes come from native state.
final class VpnController extends BaseStateController<VpnControllerState> with SequentialControllerHandler {
  final VpnRepository _repository;
  final VpnConfigurationSources _sources;
  final void Function(
    String, {
    VoidCallback? onSelected,
    VoidCallback? onError,
  })
  _saveSelection;
  final VoidCallback _notifyOperationError;
  final ValueChanged<bool> _onExitStopped;

  VpnController({
    required this._repository,
    required this._sources,
    required this._saveSelection,
    required this._notifyOperationError,
    required this._onExitStopped,
    required VpnState initialState,
    String? savedVpnProfileServerId,
  }) : super(
         initialState: VpnControllerState(
           vpnState: initialState,
           restoredServerId: initialState == VpnState.connected ? savedVpnProfileServerId : null,
         ),
       );

  VpnOperationsProcessingInfo get _vpnOperationsProcessingInfo => state.vpnOperationsProcessingInfo;

  bool get shouldShowExitDialog => state.shouldShowExitDialog;

  bool get isDisconnectedForExit => state.isDisconnectedForExit;

  bool get _isRunning => state.isRunning;

  String? get _configurationTargetId => _isRunning
      ? state.activeServerId
      : (_sources.selectedServer?.id ?? _vpnOperationsProcessingInfo.configuration?.server.id);

  @override
  bool shouldNotifyListeners(VpnControllerState previousState, VpnControllerState nextState) =>
      !previousState.hasSamePublicState(nextState);

  /// Explicit connections also retry an unchanged configuration.
  void connectToServer(
    String serverId, {
    bool isFromAutomaticLaunch = false,
    bool fallIntoRecovery = false,
  }) => handle(
    () {
      final hasConnectionActivity = _vpnOperationsProcessingInfo.requestId != 0 || _isRunning;
      final shouldSkipAutomaticLaunch = isFromAutomaticLaunch && hasConnectionActivity;
      if (state.isExitProcessing || shouldSkipAutomaticLaunch) {
        return;
      }

      _acceptConnectionUserCommand(
        serverId,
        saveSelection: false,
        fallIntoRecovery: fallIntoRecovery,
        isFromAutomaticLaunch: isFromAutomaticLaunch,
      );
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void selectAndConnectToServer(String serverId) => handle(
    () {
      if (!state.isExitProcessing) {
        _acceptConnectionUserCommand(serverId, saveSelection: true);
        _handlePendingWork();
      }
    },
    errorHandler: _onHandlerError,
    completionHandler: _savePendingServerSelection,
  );

  void disconnect() => handle(
    () {
      if (_vpnOperationsProcessingInfo.exitMode == VpnExitMode.installation) {
        return;
      }
      _cancelPendingUserCommand();

      // Preserve an explicit stop even if another connection is requested next.
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(stopRequired: true));
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  /// Installation mode locks commands and leaves VPN shutdown to the installer.
  void stopForExit({
    VpnExitMode mode = VpnExitMode.application,
    ValueChanged<String?>? onPrepared,
    void Function(Object error, StackTrace stackTrace)? onError,
  }) => handle(
    () {
      if (mode == VpnExitMode.installation) {
        _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(exitMode: mode));
        _beginExit();

        // We specifically ignore intermediate connection states
        // for restoration, we are only interested in the fully connected state.
        final String? serverId = state.vpnState == VpnState.connected ? state.appStartedServerId : null;
        onPrepared?.call(serverId);

        return;
      }

      final bool exitAlreadyStarted =
          _vpnOperationsProcessingInfo.exitMode == VpnExitMode.installation ||
          _vpnOperationsProcessingInfo.exitStage != VpnExitStage.idle;
      if (exitAlreadyStarted) {
        return;
      }

      _beginExit();

      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          exitStage: VpnExitStage.stopRequested,
        ),
      );
      _handlePendingWork();
    },
    errorHandler: onError ?? _onHandlerError,
  );

  void cancelExit({VpnExitMode mode = VpnExitMode.application}) => handle(
    () {
      final bool installerOwnsExit = _vpnOperationsProcessingInfo.exitMode == VpnExitMode.installation;
      if (installerOwnsExit && mode != VpnExitMode.installation) {
        return;
      }

      _updateState(
        state.copyWith(
          isExitProcessing: false,
          vpnOperationsProcessingInfo: _vpnOperationsProcessingInfo.copyWith(
            exitMode: VpnExitMode.application,
            exitStage: mode == VpnExitMode.installation ? _vpnOperationsProcessingInfo.exitStage : VpnExitStage.idle,
          ),
        ),
      );

      if (mode == VpnExitMode.installation) {
        _handlePendingWork();
      }
      // Previously cancelled connections stay cancelled.
    },
    errorHandler: mode == VpnExitMode.application ? _onHandlerError : null,
  );

  /// Non-desktop exit cancels preparation without stopping the system VPN.
  void onAppExiting() => handle(_beginExit, errorHandler: _onHandlerError);

  void onSourcesChanged() => handle(
    () {
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: true));
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void onNativeStateChanged(VpnState nativeState) => handle(
    () async {
      await _handleNativeStateUpdate(nativeState);
      final serverId = state.appStartedServerId;
      if (nativeState == VpnState.connected && serverId != null && !_vpnOperationsProcessingInfo.stopSubmitted) {
        unawaited(_repository.saveVpnProfileServerId(serverId));
      }
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void onResumed() => handle(
    () {
      final nativeStateRequest = Future<VpnState>.sync(_repository.requestState);
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(nativeStateRequest: ValueData(nativeStateRequest)),
      );

      unawaited(
        nativeStateRequest.then(
          (nativeState) => _onNativeStateRequestCompleted(
            nativeStateRequest: nativeStateRequest,
            nativeState: nativeState,
          ),
          onError: (Object error, StackTrace stackTrace) => _onNativeStateRequestFailed(
            nativeStateRequest: nativeStateRequest,
            error: error,
            stackTrace: stackTrace,
          ),
        ),
      );
    },
    errorHandler: _onHandlerError,
  );

  void onSourceError(Object error, StackTrace stackTrace) => handle(
    () => _reportError(error: error, stackTrace: stackTrace),
    errorHandler: _onHandlerError,
  );

  void _handlePendingWork() {
    // An async handler can outlive the controller and must not start native work.
    if (isDisposed || _vpnOperationsProcessingInfo.nativeOperation != null) {
      return;
    }

    // Exit and explicit stop take priority over connection and settings changes.
    if (state.isExitProcessing) {
      _handleExit();
    } else if (_vpnOperationsProcessingInfo.stopRequired) {
      _submitStop();
    } else if (_vpnOperationsProcessingInfo.pendingUserCommand != null) {
      _handleConnectionUserCommand();
    } else {
      _handleConfigurationSynchronization();
    }
  }

  void _acceptConnectionUserCommand(
    String serverId, {
    required bool saveSelection,
    bool fallIntoRecovery = false,
    bool isFromAutomaticLaunch = false,
  }) {
    final requestId = _vpnOperationsProcessingInfo.requestId + 1;

    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        requestId: requestId,
        windowsAutoStartServerId: const ValueData(null),
        pendingUserCommand: ValueData(
          VpnUserCommand(
            requestId: requestId,
            serverId: serverId,
            stage: saveSelection ? VpnConnectionStage.savingSelection : VpnConnectionStage.preparing,
            fallIntoRecovery: fallIntoRecovery,
            isFromAutomaticLaunch: isFromAutomaticLaunch,
          ),
        ),
        needsSynchronization: true,
      ),
    );
  }

  bool _isCurrentUserCommand(int requestId) {
    final canAcceptResult = !isDisposed && !state.isExitProcessing;

    return canAcceptResult && _vpnOperationsProcessingInfo.pendingUserCommand?.requestId == requestId;
  }

  /// Cancels preparation; a native operation already submitted must still finish.
  /// Cancellation does not clear a tracked Windows auto-start: the ID stays until a
  /// native stop is submitted, another connection command is accepted, or the service
  /// reports a non-`disconnected` state.
  void _cancelPendingUserCommand() => _updateVpnOperationsProcessingInfo(
    _vpnOperationsProcessingInfo.copyWith(
      requestId: _vpnOperationsProcessingInfo.requestId + 1,
      pendingUserCommand: const ValueData(null),
    ),
  );

  /// Runs after the selection handler yields, before the queue can replace its command.
  /// Selection registration can notify sources; those notifications must enqueue behind this handler.
  void _savePendingServerSelection() {
    final command = _vpnOperationsProcessingInfo.pendingUserCommand;
    if (state.isExitProcessing || command == null || !command.isSavingSelection) {
      return;
    }

    final requestId = command.requestId;
    try {
      _saveSelection(
        command.serverId,
        onSelected: () => _onSelectionSaved(requestId),
        onError: () => _onSelectionSaveRejected(requestId),
      );
    } catch (error, stackTrace) {
      _onSelectionFailed(
        requestId: requestId,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _onSelectionSaved(int requestId) => handle(
    () {
      if (!_isCurrentUserCommand(requestId)) {
        return;
      }

      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          pendingUserCommand: ValueData(_vpnOperationsProcessingInfo.pendingUserCommand!.onSelectionSaved()),
        ),
      );
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void _onSelectionSaveRejected(int requestId) => handle(
    () {
      if (!_isCurrentUserCommand(requestId)) {
        return;
      }

      // ServersController already published the storage error.
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(pendingUserCommand: const ValueData(null)),
      );
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void _onSelectionFailed({
    required int requestId,
    required Object error,
    required StackTrace stackTrace,
  }) => handle(
    () {
      final isCurrent = _isCurrentUserCommand(requestId);
      if (isCurrent) {
        _cancelPendingUserCommand();
      }

      // A cancelled preparation is logged without reopening the window.
      _reportError(error: error, stackTrace: stackTrace, notify: isCurrent);
    },
    errorHandler: _onHandlerError,
  );

  void _handleConnectionUserCommand() {
    final request = _vpnOperationsProcessingInfo.pendingUserCommand!;
    if (request.isSavingSelection || _sources.loading) {
      return;
    }
    // Read again after stop: settings may have changed while it was in progress.
    final configuration = _sources.configurationFor(request.serverId);
    if (_sources.hasErrors || configuration == null) {
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(pendingUserCommand: const ValueData(null)),
      );
      _handleConfigurationSynchronization();

      return;
    }
    final needsStopBeforeStart = request.stage == VpnConnectionStage.preparing && _isRunning;
    if (needsStopBeforeStart) {
      _submitStop();

      return;
    }
    _submitStart(configuration, request);
  }

  void _handleConfigurationSynchronization() {
    // Keep the submitted configuration if Windows reports Disconnected before auto-start progresses.
    final isWaitingForWindowsStart =
        state.vpnState == VpnState.disconnected && _vpnOperationsProcessingInfo.windowsAutoStartServerId != null;
    final shouldSkipSynchronization =
        !_vpnOperationsProcessingInfo.needsSynchronization || _sources.loading || isWaitingForWindowsStart;
    if (shouldSkipSynchronization || _sources.hasErrors) {
      return;
    }

    if (_sources.servers.isEmpty) {
      _submitConfigurationDeletion();

      return;
    }

    final isWaitingForStop = _vpnOperationsProcessingInfo.stopSubmitted && !_vpnOperationsProcessingInfo.startSubmitted;
    if (isWaitingForStop) {
      // Settings must not restart a session whose stop is still awaiting confirmation.
      return;
    }

    final activeServerId = state.activeServerId;
    if (_isRunning && activeServerId == null) {
      // A session whose server cannot be identified is left with its native configuration.
      return;
    }

    final isConnectedServerRemoved = _isRunning && !_sources.servers.any((server) => server.id == activeServerId);
    if (isConnectedServerRemoved) {
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: false));
      _submitStop();

      return;
    }

    final configuration = _sources.configurationFor(_configurationTargetId);
    if (configuration == null || configuration == _vpnOperationsProcessingInfo.configuration) {
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: false));

      return;
    }

    if (_isRunning) {
      if (state.restoredServerId != null && _vpnOperationsProcessingInfo.configuration == null) {
        // The saved system profile already runs these settings. Adopt them instead of
        // restarting a session that was started outside the app; later changes still apply.
        _updateVpnOperationsProcessingInfo(
          _vpnOperationsProcessingInfo.copyWith(
            configuration: ValueData(configuration),
            needsSynchronization: false,
          ),
        );

        return;
      }

      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          pendingUserCommand: ValueData(
            VpnUserCommand(
              requestId: _vpnOperationsProcessingInfo.requestId,
              serverId: configuration.server.id,
              stage: VpnConnectionStage.preparing,
              fallIntoRecovery: _vpnOperationsProcessingInfo.lastStartFallIntoRecovery,
            ),
          ),
        ),
      );

      _handleConnectionUserCommand();
    } else {
      _submitConfigurationUpdate(configuration);
    }
  }

  void _beginExit() {
    if (!state.isExitProcessing) {
      _cancelPendingUserCommand();
      _updateState(state.copyWith(isExitProcessing: true));
    }
  }

  void _handleExit() {
    if (_vpnOperationsProcessingInfo.exitStage == VpnExitStage.idle) {
      return;
    }

    if (isDisconnectedForExit) {
      // New connections stay blocked until the platform completes or cancels exit.
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(exitStage: VpnExitStage.idle));
      _onExitStopped(true);

      return;
    }

    final isWaitingForStop = _vpnOperationsProcessingInfo.stopSubmitted && !_vpnOperationsProcessingInfo.startSubmitted;
    if (_vpnOperationsProcessingInfo.exitStage == VpnExitStage.stopRequested || !isWaitingForStop) {
      _submitStop();
    }
  }

  /// Called inside a handler: reserves and starts one repository call without awaiting its reply.
  /// Completion and failure handlers enqueue the result; native state confirms the session status.
  void _submitNativeOperation({
    required VpnNativeOperation nativeOperation,
    required AsyncCallback execute,
    required VoidCallback onCompleted,
    VpnConfiguration? configuration,
  }) {
    final requestId = _vpnOperationsProcessingInfo.requestId;
    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(nativeOperation: ValueData(nativeOperation)),
    );

    // Future.sync sends synchronous call failures through the same path as asynchronous errors.
    unawaited(
      Future<void>.sync(execute).then(
        (_) => _onNativeOperationCompleted(onCompleted: onCompleted),
        onError: (Object error, StackTrace stackTrace) => _onNativeOperationFailed(
          nativeOperation: nativeOperation,
          requestId: requestId,
          configuration: configuration,
          error: error,
          stackTrace: stackTrace,
        ),
      ),
    );
  }

  Future<void> _onNativeOperationCompleted({required VoidCallback onCompleted}) => handle(
    () {
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(nativeOperation: const ValueData(null)),
      );

      onCompleted();
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  Future<void> _onNativeOperationFailed({
    required VpnNativeOperation nativeOperation,
    required int requestId,
    VpnConfiguration? configuration,
    required Object error,
    required StackTrace stackTrace,
  }) => handle(
    () {
      VpnOperationsProcessingInfo vpnOperationsProcessingInfo = _vpnOperationsProcessingInfo.copyWith(
        nativeOperation: const ValueData(null),
      );
      if (nativeOperation == VpnNativeOperation.start) {
        vpnOperationsProcessingInfo = vpnOperationsProcessingInfo.copyWith(
          windowsAutoStartServerId: const ValueData(null),
        );
      }

      if (configuration != null) {
        // Do not immediately retry the same failure; retain settings changed during it.
        final hasNewConfiguration =
            vpnOperationsProcessingInfo.needsSynchronization &&
            _sources.configurationFor(_configurationTargetId) != configuration;
        vpnOperationsProcessingInfo = vpnOperationsProcessingInfo.copyWith(
          needsSynchronization: hasNewConfiguration,
        );
      } else if (nativeOperation == VpnNativeOperation.deleteConfiguration) {
        vpnOperationsProcessingInfo = vpnOperationsProcessingInfo.copyWith(
          needsSynchronization: vpnOperationsProcessingInfo.needsSynchronization && _sources.servers.isNotEmpty,
        );
      }
      if (requestId == vpnOperationsProcessingInfo.requestId) {
        vpnOperationsProcessingInfo = vpnOperationsProcessingInfo.copyWith(pendingUserCommand: const ValueData(null));
      }
      final exitStopFailed = state.isExitProcessing && vpnOperationsProcessingInfo.exitStage != VpnExitStage.idle;
      if (exitStopFailed) {
        vpnOperationsProcessingInfo = vpnOperationsProcessingInfo.copyWith(exitStage: VpnExitStage.idle);
      }

      // A failing reply may still have reached native code; keep the submitted flags.
      _updateVpnOperationsProcessingInfo(vpnOperationsProcessingInfo);
      if (exitStopFailed) {
        _onExitStopped(false);
      }

      _reportError(error: error, stackTrace: stackTrace);
      if (nativeOperation == VpnNativeOperation.stop) {
        // Retry a failed stop only for a newer explicit request, never for background synchronization.
        final hasPendingRequest =
            _vpnOperationsProcessingInfo.stopRequired || _vpnOperationsProcessingInfo.pendingUserCommand != null;
        if (state.isExitProcessing || !hasPendingRequest) {
          return;
        }
      }

      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void _submitStart(VpnConfiguration configuration, VpnUserCommand command) {
    final requestId = _vpnOperationsProcessingInfo.requestId;
    // The Windows service can report its initial Disconnected state before auto-start connects.
    final isItWindowsAutoStart = command.isFromAutomaticLaunch && defaultTargetPlatform == TargetPlatform.windows;

    _updateState(
      state.copyWith(
        vpnState: VpnState.connecting,
        appStartedServerId: ValueData(configuration.server.id),
        restoredServerId: const ValueData(null),
        vpnOperationsProcessingInfo: _vpnOperationsProcessingInfo.copyWith(
          pendingUserCommand: ValueData(
            _vpnOperationsProcessingInfo.pendingUserCommand?.copyWith(stage: VpnConnectionStage.readyToStart),
          ),
          startSubmitted: true,
          windowsAutoStartServerId: ValueData(isItWindowsAutoStart ? configuration.server.id : null),
          lastStartFallIntoRecovery: command.fallIntoRecovery,
          nativeStateRequest: const ValueData(null),
          needsSynchronization: false,
        ),
      ),
    );

    _submitNativeOperation(
      nativeOperation: VpnNativeOperation.start,
      execute: () => _repository.start(
        server: configuration.server,
        routingProfile: configuration.routingProfile,
        excludedRoutes: configuration.excludedRoutes,
        killSwitchEnabled: configuration.killSwitchEnabled,
        logLevel: configuration.logLevel,
        fallIntoRecovery: command.fallIntoRecovery,
      ),
      configuration: configuration,
      onCompleted: () => _onNativeStartOperationCompleted(configuration, requestId),
    );
  }

  void _onNativeStartOperationCompleted(VpnConfiguration configuration, int requestId) {
    // Remember submitted work even if its connection request has since been replaced.
    _onNativeConfigurationOperationCompleted(configuration);

    if (_vpnOperationsProcessingInfo.pendingUserCommand?.requestId == requestId) {
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(pendingUserCommand: const ValueData(null)),
      );
    }
  }

  void _submitStop() {
    final isAlreadyStopped = !_isRunning && !_vpnOperationsProcessingInfo.stopSubmitted;
    if (isAlreadyStopped) {
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          stopRequired: false,
          pendingUserCommand: ValueData(_vpnOperationsProcessingInfo.pendingUserCommand?.onStopCompleted()),
        ),
      );
      _handlePendingWork();

      return;
    }

    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        stopRequired: false,
        stopSubmitted: true,
        // The submitted stop also cancels a start queued by the Windows service.
        windowsAutoStartServerId: const ValueData(null),
        exitStage: _vpnOperationsProcessingInfo.exitStage == VpnExitStage.stopRequested
            ? VpnExitStage.waitingForDisconnection
            : _vpnOperationsProcessingInfo.exitStage,
      ),
    );

    _submitNativeOperation(
      nativeOperation: VpnNativeOperation.stop,
      execute: () => _repository.stop(),
      onCompleted: _onNativeStopOperationCompleted,
    );
  }

  void _onNativeStopOperationCompleted() {
    // Release the next start; only a native event confirms disconnection.
    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        startSubmitted: false,
        pendingUserCommand: ValueData(_vpnOperationsProcessingInfo.pendingUserCommand?.onStopCompleted()),
      ),
    );
  }

  void _submitConfigurationUpdate(VpnConfiguration configuration) {
    _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: false));
    _submitNativeOperation(
      nativeOperation: VpnNativeOperation.updateConfiguration,
      execute: () => _repository.updateConfiguration(
        server: configuration.server,
        routingProfile: configuration.routingProfile,
        excludedRoutes: configuration.excludedRoutes,
        killSwitchEnabled: configuration.killSwitchEnabled,
        logLevel: configuration.logLevel,
      ),
      configuration: configuration,
      onCompleted: () => _onNativeConfigurationOperationCompleted(configuration),
    );
  }

  void _onNativeConfigurationOperationCompleted(VpnConfiguration configuration) {
    // Compare again to include settings changed during the native operation.
    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        configuration: ValueData(configuration),
        configurationDeleted: false,
        needsSynchronization: true,
      ),
    );
  }

  void _submitConfigurationDeletion() {
    final isWaitingForStop = _vpnOperationsProcessingInfo.stopSubmitted && !_vpnOperationsProcessingInfo.startSubmitted;
    if (_isRunning && !isWaitingForStop) {
      _submitStop();

      return;
    }

    if (_vpnOperationsProcessingInfo.configurationDeleted) {
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: false));

      return;
    }

    _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.copyWith(needsSynchronization: false));
    _submitNativeOperation(
      nativeOperation: VpnNativeOperation.deleteConfiguration,
      execute: () => _repository.deleteConfiguration(),
      onCompleted: () => _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          configuration: const ValueData(null),
          configurationDeleted: true,
          needsSynchronization: true,
        ),
      ),
    );
  }

  /// Settles submitted start/stop tracking and updates the shared, smoothed VPN status.
  ///
  /// A connected session that this controller did not start also restores its saved
  /// profile server ID, so the published status already carries the session's server.
  Future<void> _handleNativeStateUpdate(VpnState nativeState, {bool isFromStateRequest = false}) async {
    bool startSubmitted = _vpnOperationsProcessingInfo.startSubmitted;
    bool stopSubmitted = _vpnOperationsProcessingInfo.stopSubmitted;

    final isStopOperationPending = _vpnOperationsProcessingInfo.nativeOperation == VpnNativeOperation.stop;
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
    final vpnState = shouldPreserveStartState ? state.vpnState : nativeState;
    final windowsAutoStartServerId = _vpnOperationsProcessingInfo.windowsAutoStartServerId;

    // The Windows service can report Disconnected before it processes Start.
    // Use the flags from before this update to keep the ID for the next event.
    final shouldClearWindowsAutoStartServerId =
        !isFromStateRequest &&
        (nativeState != VpnState.disconnected ||
            !_vpnOperationsProcessingInfo.startSubmitted ||
            _vpnOperationsProcessingInfo.stopSubmitted);
    // The service can reach any running state without reporting Connecting first.
    final shouldUseWindowsAutoStartServerId =
        !isFromStateRequest &&
        nativeState != VpnState.disconnected &&
        state.appStartedServerId == null &&
        windowsAutoStartServerId != null;
    final ValueData<String>? connectedServerId;

    if (vpnState == VpnState.disconnected) {
      connectedServerId = const ValueData(null);
    } else if (shouldUseWindowsAutoStartServerId) {
      connectedServerId = ValueData(windowsAutoStartServerId);
    } else {
      connectedServerId = null;
    }

    final restoredServerId = await _resolveRestoredServerId(vpnState);

    _updateState(
      state.copyWith(
        vpnState: vpnState,
        appStartedServerId: connectedServerId,
        restoredServerId: restoredServerId,
        vpnOperationsProcessingInfo: _vpnOperationsProcessingInfo.copyWith(
          startSubmitted: startSubmitted,
          stopSubmitted: stopSubmitted,
          windowsAutoStartServerId: shouldClearWindowsAutoStartServerId ? const ValueData(null) : null,
          nativeStateRequest: const ValueData(null),
          needsSynchronization: true,
        ),
      ),
    );
  }

  /// Returns the saved profile server ID to show for [vpnState], or null to keep it.
  ///
  /// Cleared when the session cannot belong to the saved profile and kept for
  /// recovery states. Reads the repository only for a connected session that this
  /// controller did not start, and keeps the native status if the read fails.
  Future<ValueData<String>?> _resolveRestoredServerId(VpnState vpnState) async {
    if (vpnState == VpnState.disconnected || vpnState == VpnState.connecting) {
      return const ValueData(null);
    }

    if (vpnState != VpnState.connected || state.appStartedServerId != null) {
      return null;
    }

    try {
      return ValueData(await _repository.getSavedVpnProfileServerId());
    } on Object catch (error, stackTrace) {
      // The ID only refines the display of a restored session; publish the status anyway.
      _reportError(error: error, stackTrace: stackTrace, notify: false);

      return null;
    }
  }

  /// Applies a one-shot status reply on resume only if no newer update has superseded it.
  void _onNativeStateRequestCompleted({
    required Future<VpnState> nativeStateRequest,
    required VpnState nativeState,
  }) => handle(
    () async {
      if (!identical(_vpnOperationsProcessingInfo.nativeStateRequest, nativeStateRequest)) {
        // A newer native event, start or status request has superseded this reply.
        return;
      }

      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(nativeStateRequest: const ValueData(null)),
      );

      final shouldIgnoreStateReply =
          (nativeState == VpnState.disconnected) && _vpnOperationsProcessingInfo.startSubmitted;
      if (shouldIgnoreStateReply) {
        // The reply may not reflect a queued start yet.
        return;
      }

      await _handleNativeStateUpdate(nativeState, isFromStateRequest: true);
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  void _onNativeStateRequestFailed({
    required Future<VpnState> nativeStateRequest,
    required Object error,
    required StackTrace stackTrace,
  }) => handle(
    () {
      final isCurrent = identical(_vpnOperationsProcessingInfo.nativeStateRequest, nativeStateRequest);
      if (isCurrent) {
        _updateVpnOperationsProcessingInfo(
          _vpnOperationsProcessingInfo.copyWith(nativeStateRequest: const ValueData(null)),
        );
      }

      // Obsolete reads cannot affect the current session or its UI feedback.
      _reportError(
        error: error,
        stackTrace: stackTrace,
        notify: isCurrent,
      );
    },
    errorHandler: _onHandlerError,
  );

  void _updateState(VpnControllerState nextState) {
    if (nextState != state) {
      setState(nextState);
    }
  }

  void _updateVpnOperationsProcessingInfo(VpnOperationsProcessingInfo vpnOperationsProcessingInfo) =>
      _updateState(state.copyWith(vpnOperationsProcessingInfo: vpnOperationsProcessingInfo));

  void _reportError({
    required Object error,
    required StackTrace stackTrace,
    bool notify = true,
  }) {
    super.onError(error, stackTrace);

    if (notify) {
      _notifyOperationError();
    }
  }

  // Unexpected handler errors are already logged by SequentialControllerHandler.
  void _onHandlerError(Object error, StackTrace stackTrace) => _notifyOperationError();
}
