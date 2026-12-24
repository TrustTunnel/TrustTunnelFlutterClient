import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/common/router/app_routes.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_popup.dart';
import 'package:trusttunnel/feature/server/server_sharing/widgets/scope/server_sharing_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/add_server_button.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_aspect.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_controller.dart';
import 'package:trusttunnel/feature/server/servers/widget/servers_card.dart';
import 'package:trusttunnel/feature/server/servers/widget/servers_empty_placeholder.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_result.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/server_add_choice_screen.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/server_subscription_link_screen.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/snack_bar_messenger.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

class ServersScreenView extends StatefulWidget {
  final ServerData? deepLinkData;

  const ServersScreenView({
    super.key,
    this.deepLinkData,
  });

  @override
  State<ServersScreenView> createState() => _ServersScreenViewState();
}

class _ServersScreenViewState extends State<ServersScreenView> {
  static const _duplicatedSnackBarId = 'server_duplicated_snackbar';

  late ServersScopeController _serversScopeController;

  bool get canShareServers =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    final deepLinkData = widget.deepLinkData;
    if (deepLinkData != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }

        if (deepLinkData.subscriptionUrl != null) {
          _openServerSubscriptionLinkForm(context, initialSubscriptionData: deepLinkData);
        } else {
          _pushServerDetailsScreen(context, preloadedData: deepLinkData);
        }
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _serversScopeController = ServersScope.controllerOf(
      context,
      aspect: ServersScopeAspect.servers,
    );
  }

  @override
  Widget build(BuildContext context) {
    final servers = _serversScopeController.servers;

    return ScaffoldWrapper(
      child: CustomScaffoldMessenger.multi(
        messengerAspects: {AppMessengerAspects.servers, AppMessengerAspects.navigation},
        child: Builder(
          builder: (context) => Scaffold(
            appBar: CustomAppBar(
              title: context.ln.servers,
            ),
            body: servers.isEmpty
                ? ServersEmptyPlaceholder(onAdd: () => _chooseAddMethod(context))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 80),
                    itemCount: servers.length,
                    findChildIndexCallback: (key) {
                      final index = servers.indexWhere((server) => ValueKey(server.id) == key);

                      return index < 0 ? null : index;
                    },
                    itemBuilder: (_, index) {
                      final server = servers[index];

                      return Column(
                        key: ValueKey(server.id),
                        children: [
                          ServersCard(
                            server: server,
                            onEdit: () => _pushServerDetailsScreen(context, serverId: server.id),
                            onShare: canShareServers ? () => _shareServer(context, server) : null,
                            onCopyLink: () => _copyServerLink(context, server),
                            onDuplicate: () => _duplicateServer(context, server),
                          ),

                          if (index != servers.length - 1) const Divider(),
                        ],
                      );
                    },
                  ),
            floatingActionButton: servers.isEmpty
                ? null
                : AddServerButton(
                    onFromLink: () => _openServerSubscriptionLinkForm(context),
                    onManually: () => _pushServerDetailsScreen(context),
                    menuWidth: 200,
                    itemHeight: 56,
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseAddMethod(BuildContext context) async {
    final method = await context.push<ServerAddMethod>(
      const ServerAddChoiceScreen(),
      route: AppRoutes.serverAddChoice,
    );
    if (!context.mounted) {
      return;
    }

    switch (method) {
      case ServerAddMethod.fromLink:
        await _openServerSubscriptionLinkForm(context);
      case ServerAddMethod.manually:
        await _pushServerDetailsScreen(context);
      case null:
        break;
    }
  }

  Future<void> _openServerSubscriptionLinkForm(BuildContext context, {ServerData? initialSubscriptionData}) async {
    final result = await context.push<ServerSubscriptionLinkResult>(
      ServerSubscriptionLinkScreen(initialSubscriptionData: initialSubscriptionData),
      route: AppRoutes.serverSubscriptionLink,
    );
    if (!context.mounted || !mounted) {
      return;
    }

    switch (result) {
      case ImportedServerConfigurationResult(:final data):
        await _pushServerDetailsScreen(context, preloadedData: data);
      case AddedSubscriptionServerResult(:final name):
        context.showInfoSnackBar(
          messengerAspect: AppMessengerAspects.servers,
          message: context.ln.subscriptionServerAdded(name),
        );
      case null:
        break;
    }
  }

  Future<void> _pushServerDetailsScreen(
    BuildContext context, {
    ServerData? preloadedData,
    String? serverId,
  }) async {
    final Widget serverDetailsScreen;

    if (preloadedData != null) {
      serverDetailsScreen = ServerDetailsPopUp.preloaded(
        preloadedData: preloadedData,
      );
    } else {
      serverDetailsScreen = ServerDetailsPopUp(serverId: serverId);
    }

    await context.push(
      serverDetailsScreen,
      route: AppRoutes.serverDetails,
    );
  }

  void _copyServerLink(BuildContext context, Server server) =>
      ServerSharingScope.controllerOf(context, listen: false).copyLink(
        server: server.serverData,
        onCopied: () {
          if (!mounted || !context.mounted) {
            return;
          }

          context.showInfoSnackBar(
            messengerAspect: AppMessengerAspects.servers,
            message: context.ln.serverLinkCopied,
          );
        },
        onError: () => _showOperationError(context),
      );

  void _shareServer(
    BuildContext context,
    Server server,
  ) => ServerSharingScope.controllerOf(context, listen: false).share(
    server: server.serverData,
    onError: () => _showOperationError(context),
  );

  void _duplicateServer(BuildContext context, Server server) => _serversScopeController.duplicateServer(
    serverId: server.id,
    numberedName: context.ln.serverCopyNumberedName,
    onDuplicated: (duplicate) {
      if (!mounted || !context.mounted) {
        return;
      }

      context.showInfoSnackBar(
        messengerAspect: AppMessengerAspects.servers,
        message: context.ln.serverDuplicated,
        snackBarId: _duplicatedSnackBarId,
        trailingActions: [
          TextButton(
            onPressed: () {
              if (!mounted || !context.mounted) {
                return;
              }

              context.hideSnackBar(
                messengerAspect: AppMessengerAspects.servers,
                snackBarId: _duplicatedSnackBarId,
              );
              _pushServerDetailsScreen(context, serverId: duplicate.id);
            },
            child: Text(
              context.ln.edit,
              style: context.textTheme.labelLarge?.copyWith(
                color: context.colors.specialStaticWhite,
              ),
            ),
          ),
        ],
      );
    },
    onError: () => _showOperationError(context),
  );

  void _showOperationError(BuildContext context) {
    if (!mounted || !context.mounted) {
      return;
    }

    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.servers,
      message: context.ln.somethingWentWrongSnackbar,
    );
  }
}
