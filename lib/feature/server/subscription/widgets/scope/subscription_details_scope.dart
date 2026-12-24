import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_details_controller.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_details_state.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_details_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope_controller.dart';

/// Owns the controller for the subscription section of the server form.
class SubscriptionDetailsScope extends StatefulWidget {
  /// The time of the last successful refresh, or null if there was none.
  final DateTime? lastFetchedAt;

  /// The subtree that can use the subscription details controller.
  final Widget child;

  const SubscriptionDetailsScope({
    required this.lastFetchedAt,
    required this.child,
    super.key,
  });

  /// Returns the nearest subscription details controller.
  ///
  /// When [listen] is true, the caller rebuilds when refresh feedback changes.
  static SubscriptionDetailsScopeController controllerOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<_InheritedSubscriptionDetailsScope>()
        : context.getInheritedWidgetOfExactType<_InheritedSubscriptionDetailsScope>();

    return scope!.controller;
  }

  @override
  State<SubscriptionDetailsScope> createState() => _SubscriptionDetailsScopeState();
}

class _SubscriptionDetailsScopeState extends State<SubscriptionDetailsScope>
    implements SubscriptionDetailsScopeController {
  late final SubscriptionDetailsController _controller;
  late SubscriptionRefreshScopeController _refreshScopeController;

  @override
  bool get loading => _controller.state.loading;

  @override
  bool get refreshFailed => _controller.state.refreshFailed;

  @override
  void initState() {
    super.initState();
    _controller = SubscriptionDetailsController(
      requestRefresh: (serverId, onCompleted) => _refreshScopeController.refresh(serverId, onCompleted),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _refreshScopeController = SubscriptionRefreshScope.controllerOf(context, listen: false);
  }

  @override
  void didUpdateWidget(SubscriptionDetailsScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lastFetchedAt != oldWidget.lastFetchedAt) {
      _controller.refreshTimeChanged();
    }
  }

  @override
  Widget build(BuildContext context) => StateConsumer<SubscriptionDetailsController, SubscriptionDetailsState>(
    controller: _controller,
    builder: (context, state, _) => _InheritedSubscriptionDetailsScope(
      controller: this,
      loading: state.loading,
      refreshFailed: state.refreshFailed,
      child: widget.child,
    ),
  );

  @override
  void refresh(
    String serverId, {
    required VoidCallback onUpdated,
  }) => _controller.refresh(serverId, onUpdated: onUpdated);

  @override
  void copyUrl(
    SubscriptionUrl url, {
    required VoidCallback onCopied,
    required VoidCallback onError,
  }) => _controller.copyUrl(
    url,
    onCopied: onCopied,
    onError: onError,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _InheritedSubscriptionDetailsScope extends InheritedWidget {
  final SubscriptionDetailsScopeController controller;
  final bool loading;
  final bool refreshFailed;

  const _InheritedSubscriptionDetailsScope({
    required this.controller,
    required this.loading,
    required this.refreshFailed,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedSubscriptionDetailsScope oldWidget) =>
      loading != oldWidget.loading || refreshFailed != oldWidget.refreshFailed;
}
