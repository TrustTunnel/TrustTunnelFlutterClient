import 'dart:async';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/data/repository/vpn_repository.dart';
import 'package:trusttunnel/feature/vpn/controller/vpn_controller_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration_sources.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_lookup.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_exit_mode.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_native_operation.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_operations_processing_info.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_user_command.dart';

/// Coordinates user commands, saved settings and native VPN updates.
/// State transitions are smoothed, connection outcomes come from native state.
final class VpnController extends BaseStateController<VpnControllerState> with SequentialControllerHandler {
  final VpnRepository _repository;
  final VpnConfigurationSources _sources;
  final VoidCallback _notifyOperationError;
  final ValueChanged<bool> _onExitStopped;
  final void Function(
    String, {
    VoidCallback? onSelected,
    VoidCallback? onError,
  })
  _saveSelection;

  VpnController({
    required this._repository,
    required this._sources,
    required this._notifyOperationError,
    required this._onExitStopped,
    required this._saveSelection,
    required VpnState initialState,
    String? savedVpnProfileServerId,
  }) : super(
         initialState: VpnControllerState(
           vpnState: initialState,
           restoredServerId: initialState == VpnState.connected ? savedVpnProfileServerId : null,
         ),
       );

  Timer? _endpointLookupTimeout;
  Completer<void>? _nextVpnChange;

  VpnOperationsProcessingInfo get _vpnOperationsProcessingInfo => state.vpnOperationsProcessingInfo;
  bool get _isRunning => state.isRunning;

  bool get shouldShowExitDialog => state.shouldShowExitDialog;

  bool get isDisconnectedForExit => state.isDisconnectedForExit;

  String? get _configurationTargetId => _isRunning
      ? state.activeServerId
      : (_sources.selectedServer?.id ?? _vpnOperationsProcessingInfo.configuration?.server.id);

  @override
  bool shouldNotifyListeners(VpnControllerState previousState, VpnControllerState nextState) =>
      !previousState.hasSamePublicState(nextState) ||
      previousState.connectionAwaitingEndpoint?.requestId != nextState.connectionAwaitingEndpoint?.requestId ||
      previousState.isReadingNativeVpnState != nextState.isReadingNativeVpnState ||
      previousState.vpnOperationsProcessingInfo.endpointConnectionProgress !=
          nextState.vpnOperationsProcessingInfo.endpointConnectionProgress;

  /// Whether changing the saved endpoint could affect a live or starting session.
  bool mayBeUsingServerEndpoint(String serverId) => state.mayBeUsingServerEndpoint(serverId);

  /// Continues the matching connection with [endpoint] or the saved configuration if null.
  ///
  /// Ignores responses after a timeout or a newer command.
  void onConnectionEndpointLoaded(int requestId, ServerData? endpoint) => handle(
    () {
      final current = state.connectionAwaitingEndpoint;
      if (current == null || !_isCurrentUserCommand(requestId)) {
        return;
      }
      _endpointLookupTimeout?.cancel();
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          pendingUserCommand: ValueData(current.onConnectionEndpointLoaded(endpoint)),
        ),
      );
      _handlePendingWork();
    },
    errorHandler: _onHandlerError,
  );

  /// Admits an override only for a live session. Recheck storage after [onRetry].
  void replaceActiveServerEndpoint({
    required String serverId,
    required ServerData endpoint,
    required ValueChanged<VpnEndpointAttempt> onAccepted,
    required VoidCallback onRetry,
    required VoidCallback onSkipped,
    required VoidCallback onFailed,
  }) => handle(
    () {
      final info = _vpnOperationsProcessingInfo;
      final current = info.endpointConnectionProgress?.attempt;
      if (current != null && current.serverId == serverId && current.endpoint == endpoint) {
        onAccepted(current);

        return;
      }
      if (_sources.hasErrors) {
        onFailed();

        return;
      }
      if (state.isExitProcessing) {
        onSkipped();

        return;
      }
      if (_sources.loading || state.mustWaitBeforeReplacingEndpoint(serverId)) {
        final ready = _nextVpnChange ??= Completer<void>();
        unawaited(ready.future.then((_) => onRetry()));

        return;
      }
      if (!_isRunning || state.activeServerId != serverId || !_sources.requiresEndpointLookup(serverId)) {
        onSkipped();

        return;
      }
      final target = _sources.configurationFor(serverId, pendingEndpoint: endpoint);
      if (target == null) {
        onFailed();

        return;
      }
      final connected = state.vpnState == VpnState.connected;
      final attempt = VpnEndpointAttempt(
        serverId: serverId,
        endpoint: endpoint,
        previousEndpoint: connected ? _sources.connectedServerEndpoint(serverId, info.configuration) : null,
      );
      final alreadyConnected = info.nativeOperation == null && connected && info.configuration == target;
      _updateEndpointConnectionStage(
        attempt,
        alreadyConnected ? VpnEndpointStage.connected : VpnEndpointStage.preparing,
      );
      onAccepted(attempt);
      _handlePendingWork();
    },
    errorHandler: (_, _) => onFailed(),
  );

  /// Resumes synchronization only if the original connection still owns the override.
  void releaseEndpointOverride(VpnEndpointAttempt attempt) => handle(
    () {
      if (identical(_vpnOperationsProcessingInfo.endpointConnectionProgress?.attempt, attempt)) {
        _cancelEndpointLookupAndClearOverride();
        _handlePendingWork();
      }
    },
    errorHandler: _onHandlerError,
  );

  /// A newer user command cancels the right to restore the previous session.
  void restorePreviousEndpoint(VpnEndpointAttempt attempt) => handle(
    () {
      final previousEndpoint = attempt.previousEndpoint;
      if (previousEndpoint != null &&
          identical(_vpnOperationsProcessingInfo.endpointConnectionProgress?.attempt, attempt)) {
        _prepareConnectionWithEndpointOverride(attempt, previousEndpoint);
        _handlePendingWork();
      }
    },
    errorHandler: _onHandlerError,
  );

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
        _beginExit(mode: mode);

        // Only a fully connected session can be restored after installation.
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

      _beginExit(mode: mode);
      _handlePendingWork();
    },
    errorHandler: onError ?? _onHandlerError,
  );

  void cancelExit({VpnExitMode mode = VpnExitMode.application}) => handle(
    () {
      _updateState(state.onExitCancelled(mode));
      if (mode == VpnExitMode.installation) {
        _handlePendingWork();
      }
    },
    errorHandler: mode == VpnExitMode.application ? _onHandlerError : null,
  );

  /// Non-desktop exit cancels preparation without stopping the system VPN.
  void onAppExiting() => handle(_beginExit, errorHandler: _onHandlerError);

  void onSourcesChanged() => handle(
    () {
      _notifyEndpointRequestsWaitingForVpnChange();
      final update = _vpnOperationsProcessingInfo.endpointConnectionProgress?.attempt;
      if (update != null &&
          !_sources.loading &&
          !_sources.hasErrors &&
          !_sources.requiresEndpointLookup(update.serverId)) {
        _cancelPendingUserCommand();
      }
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
      _publishEndpointResultIfReady();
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

  @override
  void dispose() {
    _endpointLookupTimeout?.cancel();
    _notifyEndpointRequestsWaitingForVpnChange();
    super.dispose();
  }

  void _handlePendingWork() {
    // An async handler can outlive the controller and must not start native work.
    if (isDisposed || _vpnOperationsProcessingInfo.nativeOperation != null) {
      return;
    }

    final endpointProgress = _vpnOperationsProcessingInfo.endpointConnectionProgress;
    // Exit and explicit stop take priority over connection and settings changes.
    if (state.isExitProcessing) {
      _handleExit();
    } else if (_vpnOperationsProcessingInfo.stopRequired) {
      _submitStop();
    } else if (_vpnOperationsProcessingInfo.pendingUserCommand != null) {
      _handleConnectionUserCommand();
    } else if (endpointProgress != null && endpointProgress.stage == VpnEndpointStage.preparing) {
      _prepareConnectionWithEndpointOverride(endpointProgress.attempt, endpointProgress.attempt.endpoint);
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
    _cancelEndpointLookupAndClearOverride();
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
            endpointLookup: VpnEndpointLookup.required,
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
  void _cancelPendingUserCommand() {
    _cancelEndpointLookupAndClearOverride();
    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        requestId: _vpnOperationsProcessingInfo.requestId + 1,
        pendingUserCommand: const ValueData(null),
      ),
    );
  }

  /// Runs after the selection handler yields, before the queue can replace its command.
  /// Selection registration can notify sources, which must enqueue behind this handler.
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
    final configuration = _sources.configurationFor(request.serverId, pendingEndpoint: request.endpointOverride);
    if (_sources.hasErrors || configuration == null) {
      _cancelEndpointLookupAndClearOverride();
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(pendingUserCommand: const ValueData(null)),
      );
      _handleConfigurationSynchronization();

      return;
    }
    if (request.endpointLookup != VpnEndpointLookup.completed && _sources.requiresEndpointLookup(request.serverId)) {
      if (request.endpointLookup == VpnEndpointLookup.required) {
        _startEndpointLookupForConnection(request);
      }

      return;
    }

    if (request.endpointOverride != null && _vpnOperationsProcessingInfo.stopSubmitted) {
      return;
    }
    final needsStopBeforeStart = request.stage == VpnConnectionStage.preparing && _isRunning;
    if (needsStopBeforeStart) {
      _submitStop();

      return;
    }
    _submitStart(configuration, request);
  }

  void _startEndpointLookupForConnection(VpnUserCommand request) {
    _updateVpnOperationsProcessingInfo(
      _vpnOperationsProcessingInfo.copyWith(
        pendingUserCommand: ValueData(
          request.copyWith(endpointLookup: VpnEndpointLookup.waiting),
        ),
      ),
    );
    _endpointLookupTimeout?.cancel();
    _endpointLookupTimeout = Timer(
      const Duration(seconds: 5),
      () => onConnectionEndpointLoaded(request.requestId, null),
    );
  }

  void _notifyEndpointRequestsWaitingForVpnChange() {
    _nextVpnChange?.complete();
    _nextVpnChange = null;
  }

  void _prepareConnectionWithEndpointOverride(VpnEndpointAttempt attempt, ServerData endpoint) =>
      _updateVpnOperationsProcessingInfo(_vpnOperationsProcessingInfo.withPendingEndpointConnection(attempt, endpoint));

  void _updateEndpointConnectionStage(VpnEndpointAttempt attempt, VpnEndpointStage stage) =>
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(
          endpointConnectionProgress: ValueData((attempt: attempt, stage: stage)),
        ),
      );

  void _cancelEndpointLookupAndClearOverride() {
    _endpointLookupTimeout?.cancel();
    if (_vpnOperationsProcessingInfo.endpointConnectionProgress != null) {
      _updateVpnOperationsProcessingInfo(
        _vpnOperationsProcessingInfo.copyWith(endpointConnectionProgress: const ValueData(null)),
      );
    }
  }

  void _publishEndpointResultIfReady() {
    final stage = state.completedEndpointConnectionStage;
    if (stage != null) {
      _updateEndpointConnectionStage(_vpnOperationsProcessingInfo.endpointConnectionProgress!.attempt, stage);
    }
  }

  void _handleConfigurationSynchronization() {
    // Keep the submitted configuration if Windows reports Disconnected before auto-start progresses.
    final isWaitingForWindowsStart =
        state.vpnState == VpnState.disconnected && _vpnOperationsProcessingInfo.windowsAutoStartServerId != null;
    final shouldSkipSynchronization =
        !_vpnOperationsProcessingInfo.needsSynchronization ||
        _vpnOperationsProcessingInfo.endpointConnectionProgress != null ||
        _sources.loading ||
        isWaitingForWindowsStart;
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

  void _beginExit({VpnExitMode? mode}) {
    if (!state.isExitProcessing) {
      _cancelPendingUserCommand();
    }
    _updateState(state.onExitStarted(mode: mode));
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
      _publishEndpointResultIfReady();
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
      final info = _vpnOperationsProcessingInfo;
      final exitStopFailed = state.isExitProcessing && info.exitStage != VpnExitStage.idle;
      // Preserve settings changed during the call without retrying the same failed configuration.
      final needsSynchronization =
          info.needsSynchronization &&
          (configuration != null
              ? _sources.configurationFor(_configurationTargetId) != configuration
              : nativeOperation != VpnNativeOperation.deleteConfiguration || _sources.servers.isNotEmpty);
      _updateVpnOperationsProcessingInfo(
        info.onNativeFailure(
          operation: nativeOperation,
          failedRequestId: requestId,
          exitStopFailed: exitStopFailed,
          needsSynchronization: needsSynchronization,
        ),
      );
      if (exitStopFailed) {
        _onExitStopped(false);
      }

      final endpointProgress = info.endpointConnectionProgress;
      final serverId = configuration?.server.id ?? state.activeServerId;
      if (endpointProgress != null || _sources.requiresEndpointLookup(serverId)) {
        logger.logWarning('Native VPN operation failed for a managed server (${nativeOperation.name})');
        if (endpointProgress == null || endpointProgress.attempt.isUserConnection) {
          _notifyOperationError();
        }
      } else {
        _reportError(error: error, stackTrace: stackTrace);
      }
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
    _updateState(
      state.onStartSubmitted(
        serverId: configuration.server.id,
        command: command,
        isWindowsAutoStart: command.isFromAutomaticLaunch && defaultTargetPlatform == TargetPlatform.windows,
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
    final next = state.onNativeStateChanged(nativeState, isFromStateRequest: isFromStateRequest);
    final restoredServerId = await _resolveRestoredServerId(next.vpnState);
    _updateState(next.copyWith(restoredServerId: restoredServerId));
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
      final savedServerId = await _repository.getSavedVpnProfileServerId();

      return ValueData(savedServerId);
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

      final shouldIgnoreStateReply =
          (nativeState == VpnState.disconnected) && _vpnOperationsProcessingInfo.startSubmitted;
      if (shouldIgnoreStateReply) {
        // The reply may not reflect a queued start yet.
        _updateVpnOperationsProcessingInfo(
          _vpnOperationsProcessingInfo.copyWith(nativeStateRequest: const ValueData(null)),
        );

        return;
      }

      await _handleNativeStateUpdate(nativeState, isFromStateRequest: true);
      _publishEndpointResultIfReady();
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
      _notifyEndpointRequestsWaitingForVpnChange();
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
