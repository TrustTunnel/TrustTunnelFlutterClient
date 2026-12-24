import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/feature/settings/kill_switch/widgets/scope/kill_switch_scope.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/widgets/common/custom_switch_tile.dart';

/// Displays the saved Kill Switch setting and lets the user change it.
class KillSwitchTile extends StatelessWidget {
  const KillSwitchTile({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = KillSwitchScope.controllerOf(context);

    return MergeSemantics(
      child: CustomSwitchTile.withSwitchAtContentEdge(
        title: context.ln.killSwitch,
        subtitle: context.ln.killSwitchDescription,
        subtitleColor: context.colors.neutralDarkHover,
        value: controller.enabled,
        onChanged: controller.loading
            ? null
            : (enabled) => controller.setEnabled(
                enabled,
                onError: () {
                  if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
                    context.showInfoSnackBar(
                      messengerAspect: AppMessengerAspects.settings,
                      message: context.ln.somethingWentWrongSnackbar,
                    );
                  }
                },
              ),
      ),
    );
  }
}
