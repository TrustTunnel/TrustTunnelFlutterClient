import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/feature/server/servers/widget/servers_card_connection_button.dart';
import 'package:trusttunnel/feature/server/servers/widget/servers_card_menu_button.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope_controller.dart';
import 'package:trusttunnel/widgets/common/custom_list_tile_separated.dart';

class ServersCard extends StatefulWidget {
  final Server server;
  final VoidCallback? onShare;
  final VoidCallback onCopyLink;
  final VoidCallback onDuplicate;
  final VoidCallback onEdit;

  const ServersCard({
    super.key,
    required this.server,
    required this.onCopyLink,
    required this.onDuplicate,
    required this.onEdit,
    this.onShare,
  });

  @override
  State<ServersCard> createState() => _ServersCardState();
}

class _ServersCardState extends State<ServersCard> {
  late VpnScopeController _vpnScopeController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _vpnScopeController = VpnScope.vpnControllerOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final vpnConnectionState = _vpnScopeController.state;
    final vpnManagerState = _vpnScopeController.activeServerId == widget.server.id
        ? vpnConnectionState
        : VpnState.disconnected;

    final serverData = widget.server.serverData;
    final hasSubscription = serverData.subscriptionUrl != null;
    final automaticRefreshEnabled =
        hasSubscription && SubscriptionRefreshScope.controllerOf(context).interval?.duration != null;

    return CustomListTileSeparated(
      title: serverData.name,
      titleStyle: context.textTheme.titleSmall,
      titleTrailing: hasSubscription
          ? Icon(
              Icons.link,
              size: 20,
              color: context.colors.neutralDarkHover,
            )
          : null,
      subtitle: serverData.ipAddress,
      subtitleTrailing: automaticRefreshEnabled
          ? Padding(
              padding: context.isMobileBreakpoint ? EdgeInsets.zero : const EdgeInsets.symmetric(vertical: 5),
              child: Text(
                context.ln.subscriptionAutoRefreshCard,
                style: context.textTheme.bodyMedium?.copyWith(color: context.colors.neutralLight),
              ),
            )
          : null,
      onTileTap: widget.onEdit,
      actionBeforeDivider: ServersCardMenuButton(
        onShare: widget.onShare,
        onCopyLink: widget.onCopyLink,
        onDuplicate: widget.onDuplicate,
      ),
      trailing: ServersCardConnectionButton(
        vpnManagerState: vpnManagerState,
        onPressed: () {
          final isCurrentlyConnecting = _vpnScopeController.state != VpnState.disconnected;
          if (_vpnScopeController.activeServerId == widget.server.id && isCurrentlyConnecting) {
            _vpnScopeController.disconnect();
          } else {
            _vpnScopeController.selectAndConnectToServer(widget.server.id);
          }
        },
      ),
    );
  }
}
