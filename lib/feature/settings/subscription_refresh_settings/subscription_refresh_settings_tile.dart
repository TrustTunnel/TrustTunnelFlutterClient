import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/extensions/subscription_refresh_interval_extension.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/common/router/app_routes.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_refresh_scope.dart';
import 'package:trusttunnel/feature/settings/subscription_refresh_settings/subscription_refresh_settings_screen.dart';
import 'package:trusttunnel/widgets/common/custom_arrow_list_tile.dart';

/// The General settings row for the automatic refresh interval.
class SubscriptionRefreshSettingsTile extends StatelessWidget {
  const SubscriptionRefreshSettingsTile({super.key});

  @override
  Widget build(BuildContext context) => CustomArrowListTile(
    title: context.ln.subscriptionAutomaticRefresh,
    subtitle: SubscriptionRefreshScope.controllerOf(context).interval?.label(context),
    onTap: () => context.push(
      const SubscriptionRefreshSettingsScreen(),
      route: AppRoutes.subscriptionRefreshSettings,
    ),
  );
}
