import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/widgets/buttons/custom_floating_action_button.dart';

class AddServerButton extends StatelessWidget {
  final double menuWidth;
  final double itemHeight;
  final VoidCallback onFromLink;
  final VoidCallback onManually;

  const AddServerButton({
    super.key,
    required this.onFromLink,
    required this.onManually,
    required this.menuWidth,
    required this.itemHeight,
  });

  @override
  Widget build(BuildContext context) {
    final menuStyle = MenuTheme.of(context).style ?? const MenuStyle();
    final popupTheme = context.theme.popupMenuTheme;
    final popupShape = popupTheme.shape;
    final menuHeight = 2 * itemHeight + 2 * 8;

    return MenuAnchor(
      animated: true,
      consumeOutsideTap: true,
      crossAxisUnconstrained: false,
      style: menuStyle.copyWith(
        alignment: AlignmentDirectional.topEnd,
        fixedSize: WidgetStatePropertyAll(Size.fromWidth(menuWidth)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 8)),
        visualDensity: VisualDensity.standard,
        surfaceTintColor: WidgetStatePropertyAll(popupTheme.surfaceTintColor),
        elevation: WidgetStatePropertyAll(popupTheme.elevation),
        shape: popupShape is OutlinedBorder ? WidgetStatePropertyAll(popupShape) : null,
      ),
      alignmentOffset: Offset(
        -menuWidth,
        -menuHeight - 8,
      ),
      menuChildren: [
        FocusScope(
          autofocus: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _AddServerMenuItem(
                onTap: onFromLink,
                itemHeight: itemHeight,
                child: Text(
                  context.ln.serverAddFromLink,
                  style: context.textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _AddServerMenuItem(
                onTap: onManually,
                itemHeight: itemHeight,
                child: Text(
                  context.ln.serverAddManually,
                  style: context.textTheme.bodyLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
      builder: (context, controller, _) {
        final menuIsOpen = MenuController.maybeIsOpenOf(context) ?? false;

        return PopScope(
          canPop: !menuIsOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && controller.isOpen) {
              controller.close();
            }
          },
          child: CustomFloatingActionButton.extended(
            icon: AssetIcons.add,
            onPressed: menuIsOpen ? controller.close : controller.open,
            label: context.ln.addServer,
          ),
        );
      },
    );
  }
}

class _AddServerMenuItem extends PopupMenuItem<void> {
  const _AddServerMenuItem({
    required super.onTap,
    required super.child,
    required double itemHeight,
  }) : super(
         height: itemHeight,
         padding: const EdgeInsets.symmetric(horizontal: 12),
       );

  @override
  PopupMenuItemState<void, _AddServerMenuItem> createState() => _AddServerMenuItemState();
}

class _AddServerMenuItemState extends PopupMenuItemState<void, _AddServerMenuItem> {
  @override
  void handleTap() {
    MenuController.maybeOf(context)?.close();
    widget.onTap?.call();
  }
}
