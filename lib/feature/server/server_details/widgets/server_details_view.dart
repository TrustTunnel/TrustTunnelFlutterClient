import 'package:flutter/material.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope_aspect.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_form.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_full_screen_view.dart';
import 'package:trusttunnel/widgets/discard_changes_dialog.dart';

class ServerDetailsView extends StatefulWidget {
  const ServerDetailsView({
    super.key,
  });

  @override
  State<ServerDetailsView> createState() => _ServerDetailsViewState();
}

class _ServerDetailsViewState extends State<ServerDetailsView> {
  late bool _hasChanges;
  late bool _loading;

  @override
  void initState() {
    super.initState();
    ServerDetailsScope.controllerOf(context, listen: false).fetchServer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hasChanges = ServerDetailsScope.controllerOf(context, aspect: ServerDetailsScopeAspect.data).hasChanges;
    _loading = ServerDetailsScope.controllerOf(context, aspect: ServerDetailsScopeAspect.loading).loading;
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_hasChanges || _loading,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) {
        showDiscardChangesDialog(context);
      }
    },
    child: const ServerDetailsFullScreenView(
      body: ServerDetailsForm(),
    ),
  );
}
