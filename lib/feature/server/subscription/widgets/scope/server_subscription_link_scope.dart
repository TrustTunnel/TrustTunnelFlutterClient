import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';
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
  bool get enteringCredentials => _controller.state.credentialsServerData != null;

  @override
  bool get loading => _controller.state.loading;

  @override
  PresentationException? get error => _controller.state.error;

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

    if (widget.initialSubscriptionData != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.openInitialSubscription();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => StateConsumer<ServerSubscriptionLinkController, ServerSubscriptionLinkState>(
    controller: _controller,
    builder: (context, state, _) => _InheritedServerSubscriptionLinkScope(
      controller: this,
      enteringCredentials: state.credentialsServerData != null,
      loading: state.loading,
      error: state.error,
      child: widget.child,
    ),
  );

  @override
  void submitLink(String input) => _controller.submitLink(input);

  @override
  void submitCredentials({
    required String username,
    required String password,
  }) => _controller.submitCredentials(
    username: username,
    password: password,
  );

  @override
  void linkChanged() => _controller.linkChanged();

  @override
  void credentialsChanged() => _controller.credentialsChanged();

  @override
  void returnToLink() => _controller.returnToLink();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _InheritedServerSubscriptionLinkScope extends InheritedWidget {
  final ServerSubscriptionLinkScopeController controller;
  final bool enteringCredentials;
  final bool loading;
  final PresentationException? error;

  const _InheritedServerSubscriptionLinkScope({
    required this.controller,
    required this.enteringCredentials,
    required this.loading,
    required this.error,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedServerSubscriptionLinkScope oldWidget) =>
      enteringCredentials != oldWidget.enteringCredentials || loading != oldWidget.loading || error != oldWidget.error;
}
