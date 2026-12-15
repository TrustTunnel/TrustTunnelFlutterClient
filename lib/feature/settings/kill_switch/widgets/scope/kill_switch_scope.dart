import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/feature/settings/kill_switch/controller/kill_switch_controller.dart';
import 'package:trusttunnel/feature/settings/kill_switch/controller/kill_switch_state.dart';
import 'package:trusttunnel/feature/settings/kill_switch/domain/service/kill_switch_service.dart';
import 'package:trusttunnel/feature/settings/kill_switch/widgets/scope/kill_switch_scope_controller.dart';

/// Provides the global Kill Switch preference to Settings and VPN.
/// On platforms without the setting, renders [child] directly.
class KillSwitchScope extends StatelessWidget {
  /// Whether Kill Switch is enabled when this scope is created.
  final bool initialEnabled;

  final Widget child;

  /// Creates a scope with the Kill Switch value resolved at app startup.
  const KillSwitchScope({
    required this.initialEnabled,
    required this.child,
    super.key,
  });

  static KillSwitchScopeController controllerOf(BuildContext context, {bool listen = true}) =>
      maybeControllerOf(context, listen: listen) ?? (throw ArgumentError('KillSwitchScope not found', 'context'));

  static KillSwitchScopeController? maybeControllerOf(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<_InheritedKillSwitchScope>()
        : context.getInheritedWidgetOfExactType<_InheritedKillSwitchScope>();

    return scope?.controller;
  }

  @override
  Widget build(BuildContext context) {
    if (!KillSwitchService.isAvailable(defaultTargetPlatform)) {
      return child;
    }

    return _KillSwitchScopeProvider(initialEnabled: initialEnabled, child: child);
  }
}

class _KillSwitchScopeProvider extends StatefulWidget {
  final bool initialEnabled;
  final Widget child;

  const _KillSwitchScopeProvider({
    required this.initialEnabled,
    required this.child,
  });

  @override
  State<_KillSwitchScopeProvider> createState() => _KillSwitchScopeState();
}

class _KillSwitchScopeState extends State<_KillSwitchScopeProvider> implements KillSwitchScopeController {
  late final KillSwitchController _controller;

  @override
  bool get enabled => _controller.state.enabled;

  @override
  bool get loading => _controller.state.loading;

  @override
  void initState() {
    super.initState();
    _controller = KillSwitchController(
      repository: context.repositoryFactory.killSwitchSettingsRepository,
      initialEnabled: widget.initialEnabled,
    );
  }

  @override
  Widget build(BuildContext context) => StateConsumer<KillSwitchController, KillSwitchState>(
    controller: _controller,
    builder: (context, state, _) => _InheritedKillSwitchScope(
      controller: this,
      enabled: state.enabled,
      loading: state.loading,
      child: widget.child,
    ),
  );

  @override
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  }) => _controller.setEnabled(
    enabled,
    onError: onError,
  );

  @override
  void addListener(VoidCallback listener) => _controller.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _controller.removeListener(listener);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _InheritedKillSwitchScope extends InheritedWidget {
  final KillSwitchScopeController controller;
  final bool enabled;
  final bool loading;

  const _InheritedKillSwitchScope({
    required this.controller,
    required this.enabled,
    required this.loading,
    required super.child,
  });

  @override
  bool updateShouldNotify(_InheritedKillSwitchScope oldWidget) =>
      enabled != oldWidget.enabled || loading != oldWidget.loading;
}
