import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_details_scope.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/subscription_details_scope_controller.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/widgets/buttons/animated_refresh_button.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';

/// Shows the subscription link and the refresh command on the server form.
class SubscriptionDetailsSection extends StatelessWidget {
  /// The ID of the saved server.
  final String serverId;

  /// The stored subscription URL. Only its display form is shown or copied.
  final SubscriptionUrl url;

  /// The time of the last successful refresh, if there was one.
  final DateTime? lastFetchedAt;

  const SubscriptionDetailsSection({
    required this.serverId,
    required this.url,
    required this.lastFetchedAt,
    super.key,
  });

  @override
  Widget build(BuildContext context) => SubscriptionDetailsScope(
    lastFetchedAt: lastFetchedAt,
    child: _SubscriptionDetailsContent(
      serverId: serverId,
      url: url,
      lastFetchedAt: lastFetchedAt,
    ),
  );
}

class _SubscriptionDetailsContent extends StatefulWidget {
  final String serverId;
  final SubscriptionUrl url;
  final DateTime? lastFetchedAt;

  const _SubscriptionDetailsContent({
    required this.serverId,
    required this.url,
    required this.lastFetchedAt,
  });

  @override
  State<_SubscriptionDetailsContent> createState() => _SubscriptionDetailsContentState();
}

class _SubscriptionDetailsContentState extends State<_SubscriptionDetailsContent> {
  late SubscriptionDetailsScopeController _detailsScopeController;

  final ValueNotifier<bool> _isUrlExpandedNotifier = ValueNotifier(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _detailsScopeController = SubscriptionDetailsScope.controllerOf(context, listen: false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SubscriptionRefreshTile(
        serverId: widget.serverId,
        lastFetchedAt: widget.lastFetchedAt,
      ),
      const SizedBox(height: 16),
      ValueListenableBuilder<bool>(
        valueListenable: _isUrlExpandedNotifier,
        builder: (context, isUrlExpanded, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InputDecorator(
              decoration: InputDecoration(
                labelText: context.ln.serverLinkLabel,
                floatingLabelBehavior: FloatingLabelBehavior.always,
                isDense: true,
                constraints: const BoxConstraints(minHeight: 40),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                enabled: false,
                disabledBorder: OutlineInputBorder(borderSide: BorderSide(color: context.colors.contrast4)),
              ),
              child: Text(
                widget.url.displayUri.toString(),
                maxLines: isUrlExpanded ? null : 1,
                overflow: isUrlExpanded ? null : TextOverflow.ellipsis,
                style: context.textTheme.bodyLarge?.copyWith(color: context.colors.contrast4),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SubscriptionLinkAction(
                  icon: isUrlExpanded ? AssetIcons.collapse : AssetIcons.expand,
                  onPressed: () => _isUrlExpandedNotifier.value = !isUrlExpanded,
                  label: isUrlExpanded ? context.ln.subscriptionCollapseLink : context.ln.subscriptionExpandLink,
                ),
                _SubscriptionLinkAction(
                  icon: AssetIcons.copy,
                  onPressed: _copyUrl,
                  label: context.ln.subscriptionCopyLink,
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Icon(Icons.info, size: 24),
            Expanded(child: Text(context.ln.subscriptionManagedDetails, style: context.textTheme.bodyMedium)),
          ],
        ),
      ),
    ],
  );

  void _copyUrl() => _detailsScopeController.copyUrl(
    widget.url,
    onCopied: () {
      if (mounted) {
        context.showInfoSnackBar(
          messengerAspect: AppMessengerAspects.serverDetails,
          message: context.ln.serverLinkCopied,
        );
      }
    },
    onError: () {
      if (mounted) {
        context.showInfoSnackBar(
          messengerAspect: AppMessengerAspects.serverDetails,
          message: context.ln.somethingWentWrongSnackbar,
        );
      }
    },
  );

  @override
  void dispose() {
    _isUrlExpandedNotifier.dispose();
    super.dispose();
  }
}

class _SubscriptionLinkAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _SubscriptionLinkAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 16, 10),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        CustomIcon.small(icon: icon),
        Text(label),
      ],
    ),
  );
}

class _SubscriptionRefreshTile extends StatelessWidget {
  final String serverId;
  final DateTime? lastFetchedAt;

  const _SubscriptionRefreshTile({
    required this.serverId,
    required this.lastFetchedAt,
  });

  @override
  Widget build(BuildContext context) {
    final controller = SubscriptionDetailsScope.controllerOf(context);
    final String label;
    if (controller.loading) {
      label = context.ln.subscriptionRefreshing;
    } else if (controller.refreshFailed) {
      label = context.ln.subscriptionRefreshFailed;
    } else {
      label = _lastRefreshLabel(context);
    }

    return Row(
      spacing: 16,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(context.ln.subscriptionRefresh, style: context.textTheme.titleSmall),
                ),
                Text(label, style: context.textTheme.bodyMedium?.copyWith(color: context.colors.neutralLight)),
              ],
            ),
          ),
        ),
        Semantics(
          label: context.ln.subscriptionRefresh,
          child: AnimatedRefreshButton(
            loading: controller.loading,
            onPressed: () => controller.refresh(
              serverId,
              onUpdated: () {
                if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
                  context.showInfoSnackBar(
                    messengerAspect: AppMessengerAspects.serverDetails,
                    message: context.ln.subscriptionDetailsUpdated,
                  );
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  String _lastRefreshLabel(BuildContext context) {
    final lastFetchedAt = this.lastFetchedAt;
    if (lastFetchedAt == null) {
      return context.ln.subscriptionNeverRefreshed;
    }

    final age = DateTime.now().difference(lastFetchedAt);
    final ln = context.ln;
    if (age.inMinutes < 1) {
      return ln.subscriptionRefreshedNow;
    }
    if (age.inHours < 1) {
      return ln.subscriptionRefreshedMinutes(age.inMinutes);
    }
    if (age.inDays < 1) {
      return ln.subscriptionRefreshedHours(age.inHours);
    }
    if (age.inDays < 30) {
      return ln.subscriptionRefreshedDays(age.inDays);
    }
    if (age.inDays < 365) {
      return ln.subscriptionRefreshedMonths(age.inDays ~/ 30);
    }

    return ln.subscriptionRefreshedYears(age.inDays ~/ 365);
  }
}
