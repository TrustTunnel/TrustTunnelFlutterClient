import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/assets_images.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/widgets/default_page.dart';

class ServersEmptyPlaceholder extends StatelessWidget {
  final VoidCallback onAdd;

  const ServersEmptyPlaceholder({required this.onAdd, super.key});

  @override
  Widget build(BuildContext context) => DefaultPage.responsive(
    buttonWidth: 328,
    title: context.ln.serversEmptyTitle,
    descriptionText: context.ln.serversEmptyDescription,
    imagePath: AssetImages.server,
    buttonText: context.ln.add,
    onButtonPressed: onAdd,
  );
}
