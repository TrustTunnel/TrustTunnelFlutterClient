import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/widgets/common/custom_arrow_list_tile.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

/// Ways to add a server to the list.
enum ServerAddMethod {
  /// Read the details from a server link.
  fromLink,

  /// Enter the details in the server form.
  manually,
}

/// Shows the available ways to add the first server.
class ServerAddChoiceScreen extends StatelessWidget {
  const ServerAddChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) => ScaffoldWrapper(
    child: Scaffold(
      appBar: CustomAppBar(
        title: context.ln.addServer,
        centerTitle: true,
        leadingIconType: AppBarLeadingIconType.back,
      ),
      body: ListView(
        children: [
          CustomArrowListTile(
            title: context.ln.serverAddFromLink,
            subtitle: context.ln.serverLinkFormats,
            onTap: () => context.pop(result: ServerAddMethod.fromLink),
          ),
          CustomArrowListTile(
            title: context.ln.serverAddManually,
            onTap: () => context.pop(result: ServerAddMethod.manually),
          ),
        ],
      ),
    ),
  );
}
