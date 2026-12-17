import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope_aspect.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_delete_dialog.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';
import 'package:trusttunnel/widgets/buttons/custom_icon_button.dart';
import 'package:trusttunnel/widgets/common/scaffold_messenger_provider.dart';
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
  late bool _canSubmit;
  late final bool _editing;
  late ServerData _data;
  late bool loading;

  @override
  void initState() {
    super.initState();
    final initialDataScope = ServerDetailsScope.controllerOf(context, listen: false);
    _canSubmit = initialDataScope.canSubmit;
    _editing = initialDataScope.editing;
    _data = initialDataScope.data;
    loading = initialDataScope.loading;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final dataUpdate = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.data,
    );

    _canSubmit = dataUpdate.canSubmit;
    _data = dataUpdate.data;

    final loadingUpdate = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.loading,
    );

    loading = loadingUpdate.loading;
  }

  @override
  Widget build(BuildContext context) => ScaffoldMessenger(
    // This messenger shows feedback inside the form. Route callbacks use the parent messenger.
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
                onPressed: () => _onDelete(context),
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
            child: loading ? const SizedBox.shrink() : widget.body,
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

  void _submit(BuildContext context) => ServerDetailsScope.controllerOf(context, listen: false).submit(_onSubmitted);

  void _onDelete(BuildContext context) {
    final parentScaffoldMessenger = ScaffoldMessenger.maybeOf(context);

    showDialog(
      context: context,
      builder: (innerContext) => ScaffoldMessengerProvider(
        value: parentScaffoldMessenger ?? ScaffoldMessenger.of(innerContext),
        child: ServerDetailsDeleteDialog(
          serverName: _data.name,
          onDeletePressed: () => ServerDetailsScope.controllerOf(context, listen: false).delete(_onDeleted),
        ),
      ),
    );
  }

  void _onDeleted(String name) {
    if (!mounted) {
      return;
    }

    final serversScopeController = ServersScope.controllerOf(context, listen: false);
    final serverDetailsController = ServerDetailsScope.controllerOf(context, listen: false);

    VpnScope.vpnControllerOf(context, listen: false).disconnect();

    if (serversScopeController.selectedServer?.id == serverDetailsController.id) {
      final replacement = serversScopeController.servers.firstWhereOrNull(
        (server) => server.id != serverDetailsController.id,
      );
      serversScopeController.selectServer(replacement?.id);
    }

    if (ModalRoute.isCurrentOf(context) != true) {
      return;
    }

    if (Navigator.of(context).canPop()) {
      context.pop();
    }
    context.showInfoSnackBar(message: context.ln.serverDeletedSnackbar(name));
  }

  void _onSubmitted(String name) {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) {
      return;
    }

    final String snackbarText;
    if (_editing) {
      snackbarText = context.ln.changesSavedSnackbar;
    } else {
      snackbarText = context.ln.serverCreatedSnackbar(name);
    }

    if (Navigator.canPop(context)) {
      context.pop();
    }

    context.showInfoSnackBar(message: snackbarText);
  }
}
