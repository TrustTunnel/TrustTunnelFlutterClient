import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/controller/subscription_apply_controller.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_apply_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration_sources.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_endpoint_scope_controller.dart';

/// Connects the application-level VPN and subscription scopes without relying on frames.
class SubscriptionApplyScope extends StatefulWidget {
  /// Live session commands and notifications.
  final VpnEndpointScopeController vpn;

  /// Configuration changes shared with the refresh schedule.
  final VpnConfigurationSources sources;

  /// Subtree that can refresh subscriptions.
  final Widget child;

  const SubscriptionApplyScope({
    required this.vpn,
    required this.sources,
    required this.child,
    super.key,
  });

  @override
  State<SubscriptionApplyScope> createState() => _SubscriptionApplyScopeState();
}

class _SubscriptionApplyScopeState extends State<SubscriptionApplyScope> implements SubscriptionApplyScopeController {
  late final SubscriptionApplyController _controller;
  VpnEndpointConnectionProgress? _lastEndpointConnectionProgress;
  late ({VpnState state, String? serverId}) _lastSession;
  bool _wasReadingNativeVpnState = false;

  @override
  void initState() {
    super.initState();
    final vpn = widget.vpn;
    final servers = ServersScope.controllerOf(context, listen: false);
    _controller = SubscriptionApplyController(
      savedSubscriptionRepository: context.repositoryFactory.serverRepository,
      reloadServersAfterSubscriptionUpdate: servers.waitForServerReloadAfterSubscriptionUpdate,
      isAppExiting: () => vpn.isExitProcessing,
      mayBeUsingServerEndpoint: vpn.mayBeUsingServerEndpoint,
      getEndpointConnectionProgress: () => vpn.endpointConnectionProgress,
      replaceActiveServerEndpoint: vpn.replaceActiveServerEndpoint,
      releaseEndpointOverride: vpn.releaseEndpointOverride,
      restorePreviousEndpoint: vpn.restorePreviousEndpoint,
    );
    _lastSession = (state: vpn.vpnState, serverId: vpn.activeServerId);
    vpn.addListener(_onVpnChanged);
    _onVpnChanged();
  }

  @override
  Widget build(BuildContext context) => SubscriptionRefreshScope(
    vpn: widget.vpn,
    apply: this,
    sources: widget.sources,
    child: widget.child,
  );

  @override
  void applyPendingSubscriptionEndpoints() => _controller.applyPendingSubscriptionEndpoints();

  @override
  void promotePendingEndpointBeforeConnection(
    String serverId, {
    required VoidCallback onPrepared,
    required VoidCallback onError,
  }) => _controller.promotePendingEndpointBeforeConnection(serverId, onPrepared: onPrepared, onError: onError);

  @override
  void applyPendingEndpoint({
    required String serverId,
    required bool manual,
    required ValueChanged<SubscriptionRefreshResult> onCompleted,
  }) => _controller.applyPendingEndpoint(serverId: serverId, manual: manual, onCompleted: onCompleted);

  void _onVpnChanged() {
    final vpn = widget.vpn;
    final session = (state: vpn.vpnState, serverId: vpn.activeServerId);
    final sessionChanged = session != _lastSession && session.state != VpnState.connecting;
    final nativeStateReadFinished = _wasReadingNativeVpnState && !vpn.isReadingNativeVpnState;
    final progress = vpn.endpointConnectionProgress;
    final overrideReleased = _lastEndpointConnectionProgress != null && progress == null;
    _lastSession = session;
    _wasReadingNativeVpnState = vpn.isReadingNativeVpnState;

    if (progress != _lastEndpointConnectionProgress) {
      _lastEndpointConnectionProgress = progress;
      _controller.onVpnEndpointConnectionChanged();
    }
    if (sessionChanged || nativeStateReadFinished || overrideReleased) {
      _controller.applyPendingSubscriptionEndpoints();
    }
  }

  @override
  void dispose() {
    widget.vpn.removeListener(_onVpnChanged);
    _controller.dispose();
    super.dispose();
  }
}
