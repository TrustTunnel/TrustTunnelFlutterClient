import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';

class CustomSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool _alignSwitchToContentEdge;

  const CustomSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.subtitleColor,
  }) : _alignSwitchToContentEdge = false;

  /// Aligns the switch with the trailing content edge and uses a padded tap target.
  const CustomSwitchTile.withSwitchAtContentEdge({
    super.key,
    required this.title,
    required String this.subtitle,
    required this.value,
    required this.onChanged,
    this.subtitleColor,
  }) : _alignSwitchToContentEdge = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: _alignSwitchToContentEdge ? const EdgeInsets.symmetric(vertical: 1) : EdgeInsets.zero,
            child: Column(
              spacing: _alignSwitchToContentEdge ? 2 : 0,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.textTheme.bodyLarge,
                ),
                if (subtitle != null)
                  Visibility(
                    visible: subtitle != null,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Text(
                      subtitle ?? ' ',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: 16, right: _alignSwitchToContentEdge ? 0 : 16),
          child: Switch(
            value: value,
            onChanged: onChanged,
            padding: _alignSwitchToContentEdge ? EdgeInsets.zero : null,
            materialTapTargetSize: _alignSwitchToContentEdge ? MaterialTapTargetSize.padded : null,
          ),
        ),
      ],
    ),
  );
}
