import 'dart:async';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_apply_resolution.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/repository/saved_subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_apply_state.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';

/// Applies saved endpoints and restores a working session after a failed replacement.
final class SubscriptionApplyController extends BaseStateController<SubscriptionApplyState>
    with SequentialControllerHandler {
  final SavedSubscriptionRepository _savedSubscriptionRepository;
  final Future<void> Function() _reloadServersAfterSubscriptionUpdate;
  final bool Function() _isAppExiting;
  final bool Function(String) _mayBeUsingServerEndpoint;
  final VpnEndpointConnectionProgress? Function() _getEndpointConnectionProgress;
  final ReplaceActiveVpnEndpoint _replaceActiveServerEndpoint;
  final ValueChanged<VpnEndpointAttempt> _releaseEndpointOverride;
  final ValueChanged<VpnEndpointAttempt> _restorePreviousEndpoint;

  /// Reads live VPN information again after asynchronous storage operations.
  SubscriptionApplyController({
    required this._savedSubscriptionRepository,
    required this._reloadServersAfterSubscriptionUpdate,
    required this._isAppExiting,
    required this._mayBeUsingServerEndpoint,
    required this._getEndpointConnectionProgress,
    required this._replaceActiveServerEndpoint,
    required this._releaseEndpointOverride,
    required this._restorePreviousEndpoint,
  }) : super(initialState: const SubscriptionApplyState.idle());

  Timer? _saveResultRetryTimer;
  // Refresh callers share one response, even when persistence retries continue after a failure.
  Completer<SubscriptionRefreshResult>? _endpointApplicationResult;

  /// Applies a pending version, joining a matching connection if one is running.
  void applyPendingEndpoint({
    required String serverId,
    required bool manual,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  }) => handle(() {
    // A connection result returns through this queue. Leave it free while waiting.
    unawaited(
      _applyPendingEndpointAndReportResult(
        serverId: serverId,
        manual: manual,
        onCompleted: onCompleted,
      ),
    );
  });

  /// Publishes an inactive server before the user connection reads its configuration.
  void promotePendingEndpointBeforeConnection(
    String serverId, {
    required VoidCallback onPrepared,
    required VoidCallback onError,
  }) => handle(
    () async {
      final snapshot = await _savedSubscriptionRepository.getSubscription(serverId);
      final endpoint = snapshot?.pendingEndpoint;
      if (endpoint != null && !_isAppExiting() && !_mayBeUsingServerEndpoint(serverId)) {
        await _promotePendingEndpointForInactiveServer(serverId, endpoint);
      }
      if (!isDisposed) {
        onPrepared();
      }
    },
    errorHandler: (_, _) => onError(),
  );

  /// Revisits pending changes after startup, resume, or a native transition.
  void applyPendingSubscriptionEndpoints() => handle(() async {
    try {
      final subscriptions = await _savedSubscriptionRepository.getSubscriptions();
      for (final snapshot in subscriptions) {
        if (_isAppExiting()) {
          return;
        }
        if (snapshot.pendingEndpoint != null) {
          unawaited(
            _applyPendingEndpointAndReportResult(
              serverId: snapshot.server.id,
              manual: false,
              onCompleted: (_) {},
            ),
          );
        }
      }
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not load pending subscriptions', stackTrace: stackTrace);
    }
  });

  /// Observes both explicit connections and background replacements, even without a UI frame.
  void onVpnEndpointConnectionChanged() => handle(() {
    final endpointProgress = _getEndpointConnectionProgress();
    if (!identical(state.attempt, endpointProgress?.attempt)) {
      _saveResultRetryTimer?.cancel();
      _completeRefreshesWaitingForEndpoint(SubscriptionRefreshResult.skipped);
      if (endpointProgress == null) {
        _endpointApplicationResult = null;
        setState(const SubscriptionApplyState.idle());

        return;
      }

      _endpointApplicationResult = Completer<SubscriptionRefreshResult>();
      setState(
        SubscriptionApplyState.loading(attempt: endpointProgress.attempt, stage: SubscriptionApplyStage.connecting),
      );
    }
    if (endpointProgress == null || state.stage == SubscriptionApplyStage.savingConnectionResult) {
      return;
    }

    final attempt = endpointProgress.attempt;
    final isRestoringPreviousEndpoint = state.stage == SubscriptionApplyStage.restoringPreviousEndpoint;
    final resolution = switch (endpointProgress.stage) {
      VpnEndpointStage.preparing || VpnEndpointStage.starting => null,
      VpnEndpointStage.stopFailed => SubscriptionApplyResolution.markFailed,
      VpnEndpointStage.connected =>
        isRestoringPreviousEndpoint
            ? SubscriptionApplyResolution.markFailed
            : SubscriptionApplyResolution.confirmConnected,
      VpnEndpointStage.failed =>
        !isRestoringPreviousEndpoint && attempt.previousEndpoint != null
            ? SubscriptionApplyResolution.markFailed
            : SubscriptionApplyResolution.promotePending,
    };
    if (resolution == null) {
      return;
    }

    setState(
      SubscriptionApplyState.loading(
        attempt: attempt,
        stage: SubscriptionApplyStage.savingConnectionResult,
      ),
    );
    unawaited(
      _saveEndpointResultAndReloadServers(
        attempt: attempt,
        resolution: resolution,
        shouldRestorePreviousEndpoint:
            endpointProgress.stage == VpnEndpointStage.failed && resolution == SubscriptionApplyResolution.markFailed,
      ),
    );
  });

  @override
  void dispose() {
    _saveResultRetryTimer?.cancel();
    _completeRefreshesWaitingForEndpoint(SubscriptionRefreshResult.skipped);
    super.dispose();
  }

  void _completeRefreshesWaitingForEndpoint(SubscriptionRefreshResult result) {
    final pending = _endpointApplicationResult;
    if (pending != null && !pending.isCompleted) {
      pending.complete(result);
    }
  }

  Future<void> _applyPendingEndpointAndReportResult({
    required String serverId,
    required bool manual,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  }) async {
    SubscriptionRefreshResult result;
    try {
      result = await _applyPendingEndpoint(serverId: serverId, manual: manual);
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not apply subscription for server $serverId', stackTrace: stackTrace);
      result = SubscriptionRefreshResult.failed;
    }
    if (!isDisposed) {
      onCompleted(result);
    }
  }

  Future<bool> _promotePendingEndpointForInactiveServer(String serverId, ServerData endpoint) async {
    final endpointSaved = await _savedSubscriptionRepository.saveEndpointApplicationResult(
      id: serverId,
      endpoint: endpoint,
      resolution: SubscriptionApplyResolution.promotePending,
      // Recheck the session inside the transaction in case a connection has started.
      canSaveEndpointResult: () => !isDisposed && !_isAppExiting() && !_mayBeUsingServerEndpoint(serverId),
    );
    if (endpointSaved) {
      await _reloadServersAfterSubscriptionUpdate();
    }

    return endpointSaved;
  }

  /// Rechecks [expectedEndpoint] after a competing VPN transition.
  Future<SubscriptionRefreshResult> _applyPendingEndpoint({
    required String serverId,
    required bool manual,
    ServerData? expectedEndpoint,
  }) async {
    if (isDisposed || _isAppExiting()) {
      return SubscriptionRefreshResult.skipped;
    }
    final snapshot = await _savedSubscriptionRepository.getSubscription(serverId);
    final endpoint = snapshot?.pendingEndpoint;
    if (isDisposed || _isAppExiting() || snapshot == null) {
      return SubscriptionRefreshResult.skipped;
    }
    if (endpoint == null || (expectedEndpoint != null && expectedEndpoint != endpoint)) {
      // Another reconciliation may already have confirmed this exact version.
      return expectedEndpoint != null && snapshot.hasPrimaryEndpoint(expectedEndpoint)
          ? SubscriptionRefreshResult.updated
          : SubscriptionRefreshResult.skipped;
    }
    if (!_mayBeUsingServerEndpoint(serverId)) {
      final promoted = await _promotePendingEndpointForInactiveServer(serverId, endpoint);
      if (promoted || !manual) {
        return promoted ? SubscriptionRefreshResult.updated : SubscriptionRefreshResult.skipped;
      }
      final current = await _savedSubscriptionRepository.getSubscription(serverId);

      return current != null && current.hasPrimaryEndpoint(endpoint)
          ? SubscriptionRefreshResult.updated
          : SubscriptionRefreshResult.failed;
    }
    if (snapshot.pendingEndpointApplyFailed && !manual) {
      return SubscriptionRefreshResult.skipped;
    }

    final applicationResult = Completer<SubscriptionRefreshResult>();
    _replaceActiveServerEndpoint(
      serverId: serverId,
      endpoint: endpoint,
      onAccepted: (attempt) => _waitForEndpointApplicationResult(attempt, applicationResult),
      onSkipped: () => applicationResult.complete(SubscriptionRefreshResult.skipped),
      onFailed: () => applicationResult.complete(SubscriptionRefreshResult.failed),
      onRetry: () => applicationResult.complete(
        _applyPendingEndpoint(serverId: serverId, manual: manual, expectedEndpoint: endpoint),
      ),
    );

    return applicationResult.future;
  }

  void _waitForEndpointApplicationResult(
    VpnEndpointAttempt attempt,
    Completer<SubscriptionRefreshResult> applicationResult,
  ) => handle(() {
    final pending = _endpointApplicationResult;
    if (pending != null && identical(state.attempt, attempt)) {
      applicationResult.complete(pending.future);
    } else {
      applicationResult.complete(SubscriptionRefreshResult.skipped);
    }
  });

  bool _isCurrentEndpointAttempt(VpnEndpointAttempt attempt) =>
      !isDisposed && identical(state.attempt, attempt) && identical(_getEndpointConnectionProgress()?.attempt, attempt);

  Future<void> _saveEndpointResultAndReloadServers({
    required VpnEndpointAttempt attempt,
    required SubscriptionApplyResolution resolution,
    required bool shouldRestorePreviousEndpoint,
    bool reloadOnly = false,
  }) async {
    bool endpointSaved = reloadOnly;
    bool shouldRetrySave = false;
    try {
      if (!endpointSaved) {
        endpointSaved = await _savedSubscriptionRepository.saveEndpointApplicationResult(
          id: attempt.serverId,
          endpoint: attempt.endpoint,
          resolution: resolution,
          // A disconnect or a new selection can invalidate the attempt while Drift waits for the row.
          canSaveEndpointResult: () => _isCurrentEndpointAttempt(attempt),
        );
      }
      if (endpointSaved && resolution != SubscriptionApplyResolution.markFailed) {
        await _reloadServersAfterSubscriptionUpdate();
      }
    } on Exception catch (_, stackTrace) {
      logger.logWarning(
        'Subscription persistence failed for server ${attempt.serverId} (${resolution.name})',
        stackTrace: stackTrace,
      );
      shouldRetrySave = true;
    }

    await handle(() {
      if (!_isCurrentEndpointAttempt(attempt)) {
        return;
      }
      // Never delay recovery of a working connection for a failed database write.
      if (shouldRestorePreviousEndpoint) {
        setState(
          SubscriptionApplyState.loading(
            attempt: attempt,
            stage: SubscriptionApplyStage.restoringPreviousEndpoint,
          ),
        );
        _restorePreviousEndpoint(attempt);

        return;
      }

      if (shouldRetrySave) {
        _completeRefreshesWaitingForEndpoint(SubscriptionRefreshResult.failed);
        _saveResultRetryTimer = Timer(const Duration(minutes: 1), () {
          if (_isCurrentEndpointAttempt(attempt)) {
            unawaited(
              _saveEndpointResultAndReloadServers(
                attempt: attempt,
                resolution: resolution,
                shouldRestorePreviousEndpoint: false,
                reloadOnly: endpointSaved,
              ),
            );
          }
        });

        return;
      }
      final applied = endpointSaved && resolution == SubscriptionApplyResolution.confirmConnected;

      _completeRefreshesWaitingForEndpoint(
        applied ? SubscriptionRefreshResult.updated : SubscriptionRefreshResult.failed,
      );
      _releaseEndpointOverride(attempt);
    });
  }
}
