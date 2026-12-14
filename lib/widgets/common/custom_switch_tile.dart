import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';

class CustomSwitchTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool _withDescription;

  const CustomSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.subtitleColor,
  }) : _withDescription = false;

  /// Uses a 16-pixel gap before a centered switch with a padded tap target.
  const CustomSwitchTile.withDescription({
    super.key,
    required this.title,
    required String this.subtitle,
    required this.value,
    required this.onChanged,
    this.subtitleColor,
  }) : _withDescription = true;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: _withDescription ? const EdgeInsets.symmetric(vertical: 1) : EdgeInsets.zero,
            child: Column(
              spacing: _withDescription ? 2 : 0,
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
          padding: EdgeInsets.only(left: 16, right: _withDescription ? 0 : 16),
          child: Switch(
            value: value,
            onChanged: onChanged,
            padding: _withDescription ? EdgeInsets.zero : null,
            materialTapTargetSize: _withDescription ? MaterialTapTargetSize.padded : null,
          ),
        ),
      ],
    ),
  );
}
