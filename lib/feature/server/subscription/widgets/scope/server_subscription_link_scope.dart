import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/error/model/domain_exception.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_controller.dart';
import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_result.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope_controller.dart';

/// Owns the link form controller and provides its fields and commands to the form.
class ServerSubscriptionLinkScope extends StatefulWidget {
  /// The endpoint data from a system link, if the form opened from one.
  final ServerData? initialSubscriptionData;

  /// Called when the controller imports a configuration or adds a subscription.
  final ValueChanged<ServerSubscriptionLinkResult> onResult;

  /// The subtree that can use the link form controller.
  final Widget child;

  const ServerSubscriptionLinkScope({
    required this.initialSubscriptionData,
    required this.onResult,
    required this.child,
    super.key,
  });

  static ServerSubscriptionLinkScopeController controllerOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<_InheritedServerSubscriptionLinkScope>()
        : context.getInheritedWidgetOfExactType<_InheritedServerSubscriptionLinkScope>();

    return scope!.controller;
  }

  @override
  State<ServerSubscriptionLinkScope> createState() => _ServerSubscriptionLinkScopeState();
}

class _ServerSubscriptionLinkScopeState extends State<ServerSubscriptionLinkScope>
    implements ServerSubscriptionLinkScopeController {
  late final ServerSubscriptionLinkController _controller;

  @override
  bool get loading => _controller.state.loading;

  @override
  void initState() {
    super.initState();
    final repositoryFactory = context.repositoryFactory;
    _controller = ServerSubscriptionLinkController(
      deepLinkRepository: repositoryFactory.deepLinkRepository,
      onServersChanged: ServersScope.controllerOf(context, listen: false).fetchServers,
      serverRepository: repositoryFactory.serverRepository,
      subscriptionRepository: repositoryFactory.subscriptionRepository,
      numberedServerName: (name, number) => context.ln.serverNumberedName(name, number),
      onConfigurationImported: (data) => widget.onResult(ImportedServerConfigurationResult(data)),
      onSubscriptionAdded: (name) => widget.onResult(AddedSubscriptionServerResult(name)),
      initialSubscriptionData: widget.initialSubscriptionData,
    );

    final initialSubscriptionUrl = widget.initialSubscriptionData?.subscriptionUrl;
    if (initialSubscriptionUrl != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.submitLink(link: initialSubscriptionUrl.requestUri.toString());
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => StateConsumer<ServerSubscriptionLinkController, ServerSubscriptionLinkState>(
    controller: _controller,
    builder: (context, state, _) => _InheritedServerSubscriptionLinkScope(
      controller: this,
      loading: state.loading,
      child: widget.child,
    ),
  );

  @override
  void submitLink({void Function(DomainException)? onError, required String link}) =>
      _controller.submitLink(onError: onError, link: link);



  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _InheritedServerSubscriptionLinkScope extends InheritedWidget {
  final ServerSubscriptionLinkScopeController controller;
  final bool loading;

  const _InheritedServerSubscriptionLinkScope({
    required this.controller,
    required this.loading,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedServerSubscriptionLinkScope oldWidget) => loading != oldWidget.loading;
}
