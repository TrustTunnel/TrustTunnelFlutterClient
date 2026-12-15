import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_controller.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_refresh_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_result.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope_controller.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';

/// Provides the automatic refresh interval and the manual refresh command.
class SubscriptionRefreshScope extends StatefulWidget {
  /// The subtree that can use subscription refresh.
  final Widget child;

  /// Creates the application-level refresh scope.
  const SubscriptionRefreshScope({required this.child, super.key});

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

  @override
  SubscriptionRefreshInterval get interval => _subscriptionRefreshController.state.interval;

  @override
  void initState() {
    super.initState();
    final serversScopeController = ServersScope.controllerOf(context, listen: false);
    final vpnScopeController = VpnScope.vpnControllerOf(context, listen: false);
    final repositoryFactory = context.repositoryFactory;

    _subscriptionRefreshController = SubscriptionRefreshController(
      serverRepository: repositoryFactory.serverRepository,
      subscriptionRepository: repositoryFactory.subscriptionRepository,
      onServersChanged: serversScopeController.fetchServers,
      isServerInUse: (serverId) {
        final activeServerId = vpnScopeController.activeServerId ?? serversScopeController.selectedServer?.id;

        return vpnScopeController.state != VpnState.disconnected && activeServerId == serverId;
      },
    );
    _subscriptionRefreshController.loadIntervalAndStartRefreshes();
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
      _subscriptionRefreshController.refresh(serverId, onCompleted);

  @override
  void dispose() {
    _subscriptionRefreshController.dispose();
    super.dispose();
  }
}

class _InheritedSubscriptionRefreshScope extends InheritedWidget {
  final SubscriptionRefreshScopeController controller;
  final SubscriptionRefreshInterval interval;

  const _InheritedSubscriptionRefreshScope({
    required this.controller,
    required this.interval,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedSubscriptionRefreshScope oldWidget) => interval != oldWidget.interval;
}
