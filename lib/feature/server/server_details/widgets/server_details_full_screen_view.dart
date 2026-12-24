import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope_aspect.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope_controller.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_delete_dialog.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_controller.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/snack_bar_messenger.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope_controller.dart';
import 'package:trusttunnel/widgets/buttons/custom_icon_button.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';

class ServerDetailsFullScreenView extends StatefulWidget {
  final Widget body;

  const ServerDetailsFullScreenView({
    super.key,
    required this.body,
  });

  @override
  State<ServerDetailsFullScreenView> createState() => _ServerDetailsFullScreenViewState();
}

class _ServerDetailsFullScreenViewState extends State<ServerDetailsFullScreenView> {
  late ServersScopeController _serversController;
  late ServerDetailsScopeController _detailsController;
  late VpnScopeController _vpnController;
  late bool _canSubmit;
  late bool _editing;
  late ServerData _data;
  late bool _loading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _serversController = ServersScope.controllerOf(context, listen: false);
    _vpnController = VpnScope.vpnControllerOf(context, listen: false);
    _detailsController = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.data,
    );

    _canSubmit = _detailsController.canSubmit;
    _editing = _detailsController.editing;
    _data = _detailsController.data;

    final loadingUpdate = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.loading,
    );

    _loading = loadingUpdate.loading;
  }

  @override
  Widget build(BuildContext context) => CustomScaffoldMessenger(
    messengerAspect: AppMessengerAspects.serverDetails,
    child: Scaffold(
      appBar: CustomAppBar(
        actions: [
          if (_editing)
            Padding(
              padding: const EdgeInsets.all(4.0),
              child: CustomIconButton.square(
                icon: AssetIcons.delete,
                color: context.colors.error,
                size: 24,
                onPressed: _loading ? null : () => _showDeleteDialog(context),
              ),
            ),
        ],
        leadingIconType: AppBarLeadingIconType.back,
        centerTitle: true,
        onBackPressed: () => Navigator.of(context).maybePop(),
        title: _editing ? context.ln.editServer : context.ln.addServer,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _loading ? const SizedBox.shrink() : widget.body,
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: _canSubmit ? () => _submit(context) : null,
              child: Text(
                _editing ? context.ln.save : context.ln.add,
              ),
            ),
          ),
        ],
      ),
    ),
  );

  void _submit(BuildContext context) {
    _detailsController.submit((name) {
      if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
        _onSubmitted(context, name);
      }
    });
  }

  void _showDeleteDialog(BuildContext context) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => ServerDetailsDeleteDialog(
          serverName: _data.name,
          onDeletePressed: () => _delete(context),
        ),
      ),
    );
  }

  void _delete(BuildContext context) {
    if (!context.mounted || _loading || ModalRoute.isCurrentOf(context) != true) {
      return;
    }

    final serverId = _detailsController.id;
    if (serverId == null) {
      return;
    }

    _detailsController.delete((name) => _onDeleted(context, name, serverId: serverId));
  }

  void _onDeleted(BuildContext context, String name, {required String serverId}) {
    final isFormCurrent = context.mounted && ModalRoute.isCurrentOf(context) == true;
    if (isFormCurrent || _vpnController.activeServerId == serverId) {
      _vpnController.disconnect();
    }

    if (_serversController.selectedServer?.id == serverId) {
      final replacement = _serversController.servers.firstWhereOrNull(
        (server) => server.id != serverId,
      );
      _serversController.selectServer(replacement?.id);
    }

    if (!isFormCurrent) {
      return;
    }

    if (Navigator.canPop(context)) {
      context.pop();
    }
    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.servers,
      message: context.ln.serverDeletedSnackbar(name),
    );
  }

  void _onSubmitted(BuildContext context, String name) {
    final String snackbarText;

    if (_editing) {
      snackbarText = context.ln.changesSavedSnackbar;
    } else {
      snackbarText = context.ln.serverCreatedSnackbar(name);
    }

    if (Navigator.canPop(context)) {
      context.pop();
    }

    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.servers,
      message: snackbarText,
    );
  }
}
