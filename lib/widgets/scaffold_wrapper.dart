import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';

class ScaffoldWrapper extends StatelessWidget {
  final Widget child;

  const ScaffoldWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.backgroundSystem,
    child: Padding(
      padding: context.isMobileBreakpoint
          ? EdgeInsets.zero
          : const EdgeInsets.only(
              top: 16,
              right: 16,
              bottom: 16,
            ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(context.isMobileBreakpoint ? 0 : 16),
        child: ColoredBox(
          color: context.colors.background,
          child: child,
        ),
      ),
    ),
  );
}
