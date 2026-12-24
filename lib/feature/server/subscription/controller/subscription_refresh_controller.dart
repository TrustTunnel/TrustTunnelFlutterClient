import 'dart:async';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/model/subscription_snapshot.dart';
import 'package:trusttunnel/data/repository/saved_subscription_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_state.dart';
import 'package:trusttunnel/feature/server/subscription/domain/service/subscription_refresh_operation_service.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_request.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_scheduler.dart';

/// Coordinates automatic and manual refreshes while the application runs.
final class SubscriptionRefreshController extends BaseStateController<SubscriptionRefreshState>
    with SequentialControllerHandler {
  final SubscriptionRepository _subscriptionRepository;
  final SavedSubscriptionRepository _savedSubscriptionRepository;
  final Future<void> Function() _reloadServersAfterSubscriptionUpdate;
  final bool Function() _isAppExiting;
  final bool Function(String) _mayBeUsingServerEndpoint;
  final void Function({
    required String serverId,
    required bool manual,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  })
  _applyPendingEndpoint;
  final Future<void> Function(DateTime? refreshAt) _scheduleBackgroundRefresh;
  final SubscriptionRefreshSchedulerData _schedulerData;

  /// Uses [scheduler] for foreground concurrency, queue priority and retry timing.
  SubscriptionRefreshController({
    required this._subscriptionRepository,
    required this._savedSubscriptionRepository,
    required this._reloadServersAfterSubscriptionUpdate,
    required this._isAppExiting,
    required this._mayBeUsingServerEndpoint,
    required this._applyPendingEndpoint,
    required this._scheduleBackgroundRefresh,
    this._schedulerData = const SubscriptionRefreshSchedulerData(),
  }) : super(initialState: const SubscriptionRefreshState.initial());

  late final SubscriptionRefreshOperationService _refreshOperation = SubscriptionRefreshOperationService(
    servers: _savedSubscriptionRepository,
    subscriptions: _subscriptionRepository,
  );
  Timer? _refreshTimer;

  /// Loads the saved interval and starts automatic refreshes when enabled.
  ///
  /// The initial refresh skips subscriptions fetched within the configured interval.
  void loadIntervalAndStartRefreshes() => handle(() async {
    if (state.interval != null) {
      return;
    }
    try {
      final savedInterval = await _subscriptionRepository.getRefreshInterval();
      setState(SubscriptionRefreshState.idle(interval: savedInterval, pendingRefreshes: state.pendingRefreshes));
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not read subscription refresh interval', stackTrace: stackTrace);
      if (!isDisposed) {
        _refreshTimer?.cancel();
        _refreshTimer = Timer(_schedulerData.retryDelay, loadIntervalAndStartRefreshes);
      }

      return;
    }
    await _scheduleUpcomingRefreshes();
  });

  /// Saves [interval] and replaces the automatic schedule.
  void setInterval(
    SubscriptionRefreshInterval interval, {
    required VoidCallback onError,
  }) => handle(
    () async {
      if (interval == state.interval) {
        return;
      }

      setState(
        SubscriptionRefreshState.loading(
          interval: state.interval,
          pendingRefreshes: state.pendingRefreshes,
          deferAutomaticUntil: state.deferAutomaticUntil,
        ),
      );
      // Clear only the incoming schedule so a failed preference write keeps the current retry policy.
      if (interval.duration != null) {
        await _savedSubscriptionRepository.clearSubscriptionFailures(interval);
      }
      await _subscriptionRepository.setRefreshInterval(interval);

      setState(
        SubscriptionRefreshState.idle(
          interval: interval,
          pendingRefreshes: state.pendingRefreshes,
        ),
      );
      await _scheduleUpcomingRefreshes();
    },
    errorHandler: (error, _) {
      setState(
        SubscriptionRefreshState.error(
          interval: state.interval,
          pendingRefreshes: state.pendingRefreshes,
          deferAutomaticUntil: state.deferAutomaticUntil,
          error: error is SubscriptionRefreshIntervalSaveException
              ? error
              : const SubscriptionRefreshIntervalSaveException(),
        ),
      );
      onError();
    },
    completionHandler: () {
      if (state.error != null) {
        setState(
          SubscriptionRefreshState.idle(
            interval: state.interval,
            pendingRefreshes: state.pendingRefreshes,
            deferAutomaticUntil: state.deferAutomaticUntil,
          ),
        );
      }
    },
  );

  /// Refreshes [serverId] or joins its running request.
  void refresh({
    required String serverId,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  }) => handle(() {
    if (_isAppExiting()) {
      onCompleted(SubscriptionRefreshResult.skipped);

      return;
    }
    _enqueueSubscriptionRefresh(serverId: serverId, reason: SubscriptionRefreshReason.manual, onCompleted: onCompleted);
    _startQueuedRefreshes();
  });

  /// Publishes the latest saved configuration before starting a connection.
  void refreshSubscriptionBeforeConnection({
    required String serverId,
    required bool automatic,
    required ValueChanged<ServerData?> onPrepared,
  }) => handle(
    () async {
      if (_isAppExiting()) {
        onPrepared(null);

        return;
      }
      if (state.interval?.duration == null) {
        await _loadPendingEndpointForConnection(serverId, onPrepared);

        return;
      }
      _enqueueSubscriptionRefresh(
        serverId: serverId,
        reason: automatic ? SubscriptionRefreshReason.automatic : SubscriptionRefreshReason.connection,
        onCompleted: (_) => unawaited(_loadPendingEndpointForConnection(serverId, onPrepared)),
      );
      _startQueuedRefreshes();
    },
    errorHandler: (_, _) => onPrepared(null),
  );

  /// Recomputes deadlines after a server or application lifecycle change.
  void updateRefreshSchedule() => handle(_scheduleUpcomingRefreshes);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPendingEndpointForConnection(String serverId, ValueChanged<ServerData?> onPrepared) async {
    ServerData? endpoint;
    try {
      final latest = await _savedSubscriptionRepository.getSubscription(serverId);
      endpoint = latest?.pendingEndpoint;
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not read prepared subscription', stackTrace: stackTrace);
    }
    if (!isDisposed) {
      onPrepared(endpoint);
    }
  }

  Future<void> _scheduleUpcomingRefreshes({String? applyingServerId, String? retryServerId}) async {
    final interval = state.interval;
    if (interval == null) {
      // Leave the preference retry timer intact.
      return;
    }
    _refreshTimer?.cancel();
    _refreshTimer = null;
    if (_isAppExiting()) {
      return;
    }
    if (interval.duration == null) {
      await _scheduleBackgroundRefresh(null);

      return;
    }

    final now = DateTime.now().toUtc();
    final storageRetryAt = state.deferAutomaticUntil;
    final waitingForStorage = storageRetryAt != null && storageRetryAt.isAfter(now);
    DateTime? nextForegroundRefreshAt = waitingForStorage ? storageRetryAt : null;
    DateTime? nextBackgroundRefreshAt;
    try {
      final subscriptions = await _savedSubscriptionRepository.getSubscriptions();
      if (_isAppExiting()) {
        return;
      }
      for (final snapshot in subscriptions) {
        final serverId = snapshot.server.id;
        final refreshAt = serverId == retryServerId
            ? now.add(_schedulerData.retryDelay)
            : _nextRefreshTimeForServer(
                snapshot: snapshot,
                now: now,
                interval: interval,
              );
        if (refreshAt == null) {
          continue;
        }
        if (nextBackgroundRefreshAt == null || refreshAt.isBefore(nextBackgroundRefreshAt)) {
          nextBackgroundRefreshAt = refreshAt;
        }
        if (state.pendingRefreshes.containsKey(serverId)) {
          continue;
        }
        if (!refreshAt.isAfter(now)) {
          if (!waitingForStorage) {
            _enqueueSubscriptionRefresh(serverId: serverId, reason: SubscriptionRefreshReason.automatic);
          }

          continue;
        }

        // A background worker may have saved a new endpoint before our timer or fetch completed.
        if (serverId != applyingServerId && snapshot.pendingEndpoint != null && !snapshot.pendingEndpointApplyFailed) {
          _applyPendingEndpoint(serverId: serverId, manual: false, onCompleted: (_) {});
        }
        if (nextForegroundRefreshAt == null || refreshAt.isBefore(nextForegroundRefreshAt)) {
          nextForegroundRefreshAt = refreshAt;
        }
      }
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not load subscription schedule', stackTrace: stackTrace);
      nextForegroundRefreshAt = now.add(_schedulerData.retryDelay);
      nextBackgroundRefreshAt = nextForegroundRefreshAt;
    }

    _startQueuedRefreshes();
    if (nextForegroundRefreshAt != null) {
      final delay = nextForegroundRefreshAt.difference(DateTime.now().toUtc());
      final clockCheckInterval = _schedulerData.clockCheckInterval;
      _refreshTimer = Timer(delay < clockCheckInterval ? delay : clockCheckInterval, updateRefreshSchedule);
    }
    await _scheduleBackgroundRefresh(nextBackgroundRefreshAt);
  }

  DateTime? _nextRefreshTimeForServer({
    required SubscriptionSnapshot snapshot,
    required DateTime now,
    required SubscriptionRefreshInterval interval,
  }) => snapshot.schedule.nextRefreshAt(
    now: now,
    lastFetchedAt: snapshot.server.serverData.subscriptionLastFetchedAt,
    interval: interval,
  );

  void _enqueueSubscriptionRefresh({
    required String serverId,
    required SubscriptionRefreshReason reason,
    ValueChanged<SubscriptionRefreshResult>? onCompleted,
  }) {
    final requests = {...state.pendingRefreshes};
    final current = requests[serverId];
    final priority = _schedulerData.selectRequestReason(current, reason);
    final manual = reason == SubscriptionRefreshReason.manual;
    requests[serverId] = SubscriptionRefreshRequest(
      reason: priority,
      running: current?.running ?? false,
      manualRequested: manual || (current?.manualRequested ?? false),
      onRefreshCompleted: [...?current?.onRefreshCompleted, if (manual) ?onCompleted],
      onSubscriptionFetched: [...?current?.onSubscriptionFetched, if (!manual) ?onCompleted],
    );
    _updatePendingRefreshes(requests);
  }

  void _updatePendingRefreshes(Map<String, SubscriptionRefreshRequest> requests, {DateTime? deferAutomaticUntil}) =>
      setState(
        SubscriptionRefreshState.idle(
          interval: state.interval,
          pendingRefreshes: Map.unmodifiable(requests),
          deferAutomaticUntil: deferAutomaticUntil ?? state.deferAutomaticUntil,
        ),
      );

  void _startQueuedRefreshes() {
    if (_isAppExiting()) {
      return;
    }

    final storageRetryAt = state.deferAutomaticUntil;
    final ready = _schedulerData
        .requestsToStart(
          state.pendingRefreshes,
          waitingForStorage: storageRetryAt != null && storageRetryAt.isAfter(DateTime.now().toUtc()),
        )
        .toList();
    if (ready.isEmpty) {
      return;
    }

    final requests = {...state.pendingRefreshes};
    for (final entry in ready) {
      final request = entry.value;
      requests[entry.key] = SubscriptionRefreshRequest(
        reason: request.reason,
        onRefreshCompleted: request.onRefreshCompleted,
        onSubscriptionFetched: request.onSubscriptionFetched,
        manualRequested: request.manualRequested,
        running: true,
      );
      // Connect determines queue priority, while manual refresh bypasses the deadline.
      unawaited(
        _fetchAndSaveSubscription(
          serverId: entry.key,
          reason: request.manualRequested ? SubscriptionRefreshReason.manual : request.reason,
          interval: state.interval ?? SubscriptionRefreshInterval.never,
        ),
      );
    }
    _updatePendingRefreshes(requests);
  }

  Future<void> _fetchAndSaveSubscription({
    required String serverId,
    required SubscriptionRefreshReason reason,
    required SubscriptionRefreshInterval interval,
  }) async {
    SubscriptionRefreshResult result = SubscriptionRefreshResult.failed;
    bool storageFailed = false;
    bool retryServer = false;
    try {
      result = await _refreshOperation.run(
        serverId: serverId,
        reason: reason,
        interval: interval,
        shouldDeferEndpointReplacement: () => _mayBeUsingServerEndpoint(serverId),
      );
    } on SubscriptionStorageException catch (_, stackTrace) {
      logger.logWarning('Subscription storage failed for server $serverId', stackTrace: stackTrace);
      storageFailed = true;
    } on Object catch (error, stackTrace) {
      // Keep an unexpected failure local to this server and avoid logging request data.
      logger.logWarning(
        'Subscription refresh failed for server $serverId (${error.runtimeType})',
        stackTrace: stackTrace,
      );
      retryServer = true;
    }
    SubscriptionRefreshRequest? completed;
    await handle(() {
      final requests = {...state.pendingRefreshes};
      final finished = requests.remove(serverId);
      if (result == SubscriptionRefreshResult.skipped &&
          reason != SubscriptionRefreshReason.manual &&
          finished != null &&
          finished.manualRequested) {
        requests[serverId] = SubscriptionRefreshRequest(
          reason: SubscriptionRefreshReason.manual,
          onRefreshCompleted: finished.onRefreshCompleted,
          onSubscriptionFetched: finished.onSubscriptionFetched,
          manualRequested: true,
        );
      } else {
        completed = finished;
      }
      _updatePendingRefreshes(
        requests,
        deferAutomaticUntil: storageFailed ? DateTime.now().toUtc().add(_schedulerData.retryDelay) : null,
      );
      _startQueuedRefreshes();
    });

    // Queue only after the previous handler has finished. This request applies its own pending endpoint.
    final applyingServerId = result == SubscriptionRefreshResult.pending ? serverId : null;
    unawaited(
      handle(
        () => _scheduleUpcomingRefreshes(
          applyingServerId: applyingServerId,
          retryServerId: retryServer ? serverId : null,
        ),
      ),
    );

    final request = completed;
    if (request != null) {
      await _publishRefreshAndNotifyCallers(
        serverId: serverId,
        request: request,
        result: result,
      );
    }
  }

  Future<void> _publishRefreshAndNotifyCallers({
    required String serverId,
    required SubscriptionRefreshRequest request,
    required SubscriptionRefreshResult result,
  }) async {
    if (result != SubscriptionRefreshResult.failed && result != SubscriptionRefreshResult.skipped) {
      try {
        await _reloadServersAfterSubscriptionUpdate();
      } on SubscriptionPublicationException catch (_, stackTrace) {
        logger.logWarning('Could not publish refreshed servers', stackTrace: stackTrace);
        result = SubscriptionRefreshResult.failed;
      }
    }
    final fetchResult = result;
    for (final callback in request.onSubscriptionFetched) {
      unawaited(handle(() => callback(fetchResult)));
    }
    if (result == SubscriptionRefreshResult.pending) {
      final completed = Completer<SubscriptionRefreshResult>();
      _applyPendingEndpoint(serverId: serverId, manual: request.manualRequested, onCompleted: completed.complete);
      result = await completed.future;
    }
    for (final callback in request.onRefreshCompleted) {
      unawaited(handle(() => callback(result)));
    }
  }
}
