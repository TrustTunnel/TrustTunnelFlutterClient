import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/background/subscription_background_scheduler.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_controller.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_state.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_apply_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope_controller.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration_sources.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_endpoint_scope_controller.dart';

/// Provides the automatic refresh interval and the manual refresh command.
class SubscriptionRefreshScope extends StatefulWidget {
  /// The subtree that can use subscription refresh.
  final Widget child;

  /// Direct session notifications remain available while the window is hidden.
  final VpnEndpointScopeController vpn;

  /// Applies pending endpoints independently of the refresh queue.
  final SubscriptionApplyScopeController apply;

  /// Settings used to determine when subscription data is ready.
  final VpnConfigurationSources sources;

  const SubscriptionRefreshScope({
    required this.vpn,
    required this.apply,
    required this.sources,
    required this.child,
    super.key,
  });

  /// Returns the controller for this scope.
  ///
  /// When [listen] is true, interval changes rebuild the calling widget.
  static SubscriptionRefreshScopeController controllerOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<_InheritedSubscriptionRefreshScope>()
        : context.getInheritedWidgetOfExactType<_InheritedSubscriptionRefreshScope>();

    return scope!.controller;
  }

  @override
  State<SubscriptionRefreshScope> createState() => _SubscriptionRefreshScopeState();
}

class _SubscriptionRefreshScopeState extends State<SubscriptionRefreshScope>
    implements SubscriptionRefreshScopeController {
  late final SubscriptionRefreshController _subscriptionRefreshController;
  late final AppLifecycleListener _lifecycle;
  late final ServersScopeController _servers;
  late final VpnEndpointScopeController _vpn;
  late final VpnConfigurationSources _sources;
  int? _lastEndpointLookupRequestId;
  Set<String> _subscribedServerIds = const {};
  bool _hasLoadedSubscriptionIds = false;
  bool _wasExiting = false;

  @override
  void initState() {
    super.initState();
    _vpn = widget.vpn;
    _sources = widget.sources;
    _servers = ServersScope.controllerOf(context, listen: false);
    _subscriptionRefreshController = SubscriptionRefreshController(
      subscriptionRepository: context.repositoryFactory.subscriptionRepository,
      savedSubscriptionRepository: context.repositoryFactory.serverRepository,
      reloadServersAfterSubscriptionUpdate: _servers.waitForServerReloadAfterSubscriptionUpdate,
      isAppExiting: () => _vpn.isExitProcessing,
      mayBeUsingServerEndpoint: _vpn.mayBeUsingServerEndpoint,
      applyPendingEndpoint: widget.apply.applyPendingEndpoint,
      scheduleBackgroundRefresh: SubscriptionBackgroundScheduler().schedule,
    )..loadIntervalAndStartRefreshes();
    _lifecycle = AppLifecycleListener(onResume: _onResumed);
    _sources.addListener(_onSourcesChanged);
    _vpn.addListener(_onVpnChanged);
    _onVpnChanged();
    _onSourcesChanged();
  }

  @override
  Widget build(BuildContext context) => StateConsumer<SubscriptionRefreshController, SubscriptionRefreshState>(
    controller: _subscriptionRefreshController,
    buildWhen: (previous, current) => previous.interval != current.interval,
    builder: (context, state, child) => _InheritedSubscriptionRefreshScope(
      controller: this,
      interval: state.interval,
      child: widget.child,
    ),
  );

  @override
  void setInterval(SubscriptionRefreshInterval interval, {required VoidCallback onError}) =>
      _subscriptionRefreshController.setInterval(interval, onError: onError);

  @override
  void refresh(String serverId, ValueChanged<SubscriptionRefreshResult> onCompleted) =>
      _subscriptionRefreshController.refresh(serverId: serverId, onCompleted: onCompleted);

  void _onResumed() {
    _servers.fetchServers(onLoaded: widget.apply.applyPendingSubscriptionEndpoints);
    _subscriptionRefreshController.updateRefreshSchedule();
  }

  void _onSourcesChanged() {
    if (_sources.loading || _sources.hasErrors) {
      return;
    }
    final ids = _sources.subscribedServerIds;
    if (!setEquals(_subscribedServerIds, ids)) {
      _subscribedServerIds = ids;
      _subscriptionRefreshController.updateRefreshSchedule();
    }
    if (!_hasLoadedSubscriptionIds) {
      _hasLoadedSubscriptionIds = true;
      widget.apply.applyPendingSubscriptionEndpoints();
    }
  }

  void _onVpnChanged() {
    if (_wasExiting != _vpn.isExitProcessing) {
      _wasExiting = _vpn.isExitProcessing;
      _subscriptionRefreshController.updateRefreshSchedule();
    }

    final request = _vpn.connectionAwaitingEndpoint;
    if (request == null || request.requestId == _lastEndpointLookupRequestId) {
      return;
    }
    _lastEndpointLookupRequestId = request.requestId;
    widget.apply.promotePendingEndpointBeforeConnection(
      request.serverId,
      onPrepared: () {
        if (!mounted || _vpn.connectionAwaitingEndpoint?.requestId != request.requestId) {
          return;
        }
        _subscriptionRefreshController.refreshSubscriptionBeforeConnection(
          serverId: request.serverId,
          automatic: request.isFromAutomaticLaunch,
          onPrepared: (endpoint) => _vpn.onConnectionEndpointLoaded(request.requestId, endpoint),
        );
      },
      onError: () => _vpn.onConnectionEndpointLoaded(request.requestId, null),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _vpn.removeListener(_onVpnChanged);
    _sources.removeListener(_onSourcesChanged);
    _subscriptionRefreshController.dispose();
    super.dispose();
  }

  @override
  SubscriptionRefreshInterval? get interval => _subscriptionRefreshController.state.interval;
}

class _InheritedSubscriptionRefreshScope extends InheritedWidget {
  final SubscriptionRefreshScopeController controller;
  final SubscriptionRefreshInterval? interval;

  const _InheritedSubscriptionRefreshScope({
    required this.controller,
    required this.interval,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedSubscriptionRefreshScope oldWidget) => interval != oldWidget.interval;
}
