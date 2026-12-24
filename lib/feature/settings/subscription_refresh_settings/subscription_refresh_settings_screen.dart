import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/extensions/subscription_refresh_interval_extension.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/snack_bar_messenger.dart';
import 'package:trusttunnel/widgets/common/custom_radio_list_tile.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

class SubscriptionRefreshSettingsScreen extends StatelessWidget {
  const SubscriptionRefreshSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subscriptionRefreshScopeController = SubscriptionRefreshScope.controllerOf(context);
    final selectedInterval = subscriptionRefreshScopeController.interval;

    return ScaffoldWrapper(
      child: CustomScaffoldMessenger(
        messengerAspect: AppMessengerAspects.subscriptionRefreshSettings,
        child: Scaffold(
          appBar: CustomAppBar(
            title: context.ln.subscriptionAutomaticRefresh,
            centerTitle: true,
            titleSpacing: 6,
            leadingIconType: AppBarLeadingIconType.back,
          ),
          body: ListView(
            children: [
              for (final interval in SubscriptionRefreshInterval.values)
                CustomRadioListTile<SubscriptionRefreshInterval?>(
                  value: interval,
                  groupValue: selectedInterval,
                  title: interval.label(context),
                  subTitle: switch (interval) {
                    SubscriptionRefreshInterval.daily => context.ln.subscriptionIntervalDefault,
                    SubscriptionRefreshInterval.never => context.ln.subscriptionIntervalManualOnly,
                    _ => null,
                  },
                  radioColor: context.colors.neutralBlack,
                  onChanged: (_) => subscriptionRefreshScopeController.setInterval(
                    interval,
                    onError: () {
                      if (context.mounted) {
                        context.showInfoSnackBar(
                          messengerAspect: AppMessengerAspects.subscriptionRefreshSettings,
                          message: context.ln.somethingWentWrongSnackbar,
                        );
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
