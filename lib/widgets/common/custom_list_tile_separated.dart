import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';

class CustomListTileSeparated extends StatelessWidget {
  final String title;
  final String? subtitle;

  /// Optional content below the subtitle.
  final Widget? subtitleTrailing;

  /// Optional content next to the title.
  final Widget? titleTrailing;

  final Widget? trailing;
  final Widget? actionBeforeDivider;
  final VoidCallback? onTileTap;
  final bool showVerticalDivider;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;

  const CustomListTileSeparated({
    super.key,
    required this.title,
    this.onTileTap,
    this.trailing,
    this.actionBeforeDivider,
    this.showVerticalDivider = true,
    this.titleStyle,
    this.titleTrailing,
    this.subtitle,
    this.subtitleTrailing,
    this.subtitleStyle,
  });

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      children: [
        Flexible(
          fit: FlexFit.tight,
          child: InkWell(
            onTap: onTileTap,
            child: Ink(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (titleTrailing == null)
                      Text(title, style: titleStyle ?? context.textTheme.bodyLarge)
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          Flexible(child: Text(title, style: titleStyle ?? context.textTheme.bodyLarge)),
                          titleTrailing!,
                        ],
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: subtitleStyle ?? context.textTheme.bodyMedium,
                      ),
                    ],
                    ?subtitleTrailing,
                  ],
                ),
              ),
            ),
          ),
        ),
        ?actionBeforeDivider,
        if (showVerticalDivider)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: VerticalDivider(
              color: context.theme.dividerTheme.color,
            ),
          ),
        if (trailing != null)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: trailing!,
          ),
      ],
    ),
  );
}
