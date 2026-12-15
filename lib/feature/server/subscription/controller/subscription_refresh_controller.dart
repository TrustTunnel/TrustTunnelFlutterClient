import 'dart:async';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_result.dart';

/// Coordinates automatic and manual refreshes while the application runs.
final class SubscriptionRefreshController extends BaseStateController<SubscriptionRefreshState>
    with SequentialControllerHandler {
  final ServerRepository _serverRepository;
  final SubscriptionRepository _subscriptionRepository;
  final bool Function(String serverId) _isServerInUse;
  final VoidCallback _onServersChanged;

  SubscriptionRefreshController({
    required this._serverRepository,
    required this._subscriptionRepository,
    required this._isServerInUse,
    required this._onServersChanged,
  }) : super(initialState: const SubscriptionRefreshState.initial());

  Timer? _refreshTimer;

  /// Loads the saved interval and starts automatic refreshes when enabled.
  ///
  /// The initial refresh skips subscriptions fetched within the configured interval.
  void loadIntervalAndStartRefreshes() => handle(() async {
    final savedInterval = await _subscriptionRepository.getRefreshInterval();

    setState(
      SubscriptionRefreshState.idle(
        interval: savedInterval,
        pendingRefreshes: state.pendingRefreshes,
      ),
    );
    _scheduleAutomaticRefresh();
    final interval = savedInterval.duration;
    if (interval != null) {
      unawaited(_refreshSubscriptions(interval, skipRecentlyFetched: true));
    }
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
        ),
      );
      await _subscriptionRepository.setRefreshInterval(interval);
      if (isDisposed) {
        return;
      }

      setState(
        SubscriptionRefreshState.idle(
          interval: interval,
          pendingRefreshes: state.pendingRefreshes,
        ),
      );
      _scheduleAutomaticRefresh();
    },
    errorHandler: (error, _) {
      setState(
        SubscriptionRefreshState.error(
          interval: state.interval,
          pendingRefreshes: state.pendingRefreshes,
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
          ),
        );
      }
    },
  );

  /// Refreshes [serverId] or joins its running request.
  ///
  /// Delivers the result to [onCompleted] while this controller is active.
  void refresh(
    String serverId,
    ValueChanged<SubscriptionRefreshResult> onCompleted,
  ) => handle(() => _startRefresh(serverId, onCompleted: onCompleted));

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _scheduleAutomaticRefresh() {
    _refreshTimer?.cancel();
    final interval = state.interval.duration;
    _refreshTimer = interval == null
        ? null
        : Timer.periodic(interval, (_) => unawaited(_refreshSubscriptions(interval)));
  }

  Future<void> _refreshSubscriptions(
    Duration interval, {
    bool skipRecentlyFetched = false,
  }) async {
    try {
      final servers = await _serverRepository.getAllServers();
      await handle(() {
        if (state.interval.duration != interval) {
          return;
        }

        final now = DateTime.now();
        for (final server in servers) {
          final data = server.serverData;
          if (data.subscriptionUrl == null) {
            continue;
          }

          final lastFetchedAt = data.subscriptionLastFetchedAt;
          if (skipRecentlyFetched && lastFetchedAt != null && now.difference(lastFetchedAt) < interval) {
            continue;
          }

          _startRefresh(server.id);
        }
      });
    } on Exception {
      logger.logWarning('Could not load servers for subscription refresh');
    }
  }

  void _startRefresh(String serverId, {ValueChanged<SubscriptionRefreshResult>? onCompleted}) {
    final pendingRefreshes = state.pendingRefreshes;
    final currentCallbacks = pendingRefreshes[serverId];
    if (currentCallbacks != null && onCompleted == null) {
      return;
    }

    final callbacks = [...?currentCallbacks];
    if (onCompleted != null) {
      callbacks.add(onCompleted);
    }
    setState(
      SubscriptionRefreshState.idle(
        interval: state.interval,
        pendingRefreshes: Map.unmodifiable({
          ...pendingRefreshes,
          serverId: List.unmodifiable(callbacks),
        }),
      ),
    );

    if (currentCallbacks == null) {
      // A request can run while the controller saves the interval or starts other requests.
      unawaited(_runRefresh(serverId));
    }
  }

  Future<void> _runRefresh(String serverId) async {
    SubscriptionRefreshResult result = SubscriptionRefreshResult.failed;
    try {
      result = await _fetchAndSave(serverId);
    } on Exception {
      logger.logWarning('Subscription refresh failed for server $serverId');
    } finally {
      List<ValueChanged<SubscriptionRefreshResult>> callbacks = const [];
      await handle(() {
        final pendingRefreshes = {...state.pendingRefreshes};
        callbacks = pendingRefreshes.remove(serverId) ?? const [];
        setState(
          SubscriptionRefreshState.idle(
            interval: state.interval,
            pendingRefreshes: Map.unmodifiable(pendingRefreshes),
          ),
        );

        if (result != SubscriptionRefreshResult.failed) {
          _onServersChanged();
        }
      });

      for (final callback in callbacks) {
        unawaited(handle(() => callback(result)));
      }
    }
  }

  Future<SubscriptionRefreshResult> _fetchAndSave(String serverId) async {
    final server = await _serverRepository.getServerById(id: serverId);
    if (server == null || server.serverData.subscriptionUrl == null || isDisposed) {
      return SubscriptionRefreshResult.failed;
    }

    final refreshedData = await _subscriptionRepository.refresh(server.serverData);
    final currentServer = await _serverRepository.getServerById(id: serverId);
    if (currentServer == null || isDisposed) {
      return SubscriptionRefreshResult.failed;
    }

    final currentData = currentServer.serverData;
    if (currentData.subscriptionUrl != refreshedData.subscriptionUrl) {
      return SubscriptionRefreshResult.failed;
    }

    final endpointChanged = _endpointChanged(currentData, refreshedData);
    // Wait for SDK support to apply a new endpoint to an active VPN session.
    if (endpointChanged && _isServerInUse(serverId)) {
      logger.logWarning('Subscription refresh deferred for active server $serverId');

      return SubscriptionRefreshResult.failed;
    }

    final saved = await _serverRepository.updateSubscription(
      id: serverId,
      request: refreshedData,
      endpointChanged: endpointChanged,
    );
    if (!saved) {
      return SubscriptionRefreshResult.failed;
    }

    return endpointChanged ? SubscriptionRefreshResult.updated : SubscriptionRefreshResult.unchanged;
  }

  bool _endpointChanged(ServerData currentData, ServerData refreshedData) =>
      currentData !=
      refreshedData.copyWith(
        name: currentData.name,
        dnsServers: currentData.dnsServers,
        routingProfileId: currentData.routingProfileId,
        selected: currentData.selected,
        subscriptionLastFetchedAt: ValueData(currentData.subscriptionLastFetchedAt),
      );
}
