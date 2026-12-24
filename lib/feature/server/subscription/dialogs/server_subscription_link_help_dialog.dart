import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';

/// Explains the supported server link formats.
class ServerSubscriptionLinkHelpDialog extends StatelessWidget {
  const ServerSubscriptionLinkHelpDialog({super.key});

  @override
  Widget build(BuildContext context) => AlertDialog(
    constraints: const BoxConstraints(maxWidth: 312),
    scrollable: true,
    title: Text(context.ln.serverLinkHelpTitle),
    content: Text(context.ln.serverLinkHelpText),
    actions: [
      TextButton(
        onPressed: context.pop,
        child: Text(context.ln.serverLinkHelpDismiss),
      ),
    ],
  );
}
