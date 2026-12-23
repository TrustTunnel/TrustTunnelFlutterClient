import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/feature/settings/logs_manager/model/export_logs_archive.dart';
import 'package:trusttunnel/feature/settings/logs_manager/widgets/scope/logs_manager_scope.dart';
import 'package:trusttunnel/feature/settings/logs_manager/widgets/scope/logs_manager_scope_controller.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/app_messenger_aspects.dart';
import 'package:trusttunnel/widgets/common/custom_arrow_list_tile.dart';

class DownloadAppLogsTile extends StatefulWidget {
  const DownloadAppLogsTile({super.key});

  @override
  State<DownloadAppLogsTile> createState() => _DownloadAppLogsTileState();
}

class _DownloadAppLogsTileState extends State<DownloadAppLogsTile> {
  static const _exportProgressSnackBarId = 'export_logs_progress_snackbar';
  static const _archiveReadySnackBarId = 'export_logs_archive_ready_snackbar';

  late LogsManagerScopeController _controller;

  bool get _isShareAvailableOnPlatform =>
      defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = LogsManagerScope.controllerOf(context);
  }

  @override
  Widget build(BuildContext context) => CustomArrowListTile(
    title: context.ln.downloadAppLogs,
    trailingIcon: AssetIcons.fileDownload,
    onTap: _onExportLogsPressed,
  );

  void _onExportLogsPressed() {
    _controller.exportLogs(
      onArchiveReady: _showArchiveReadySnackBar,
      onError: _onExportLogsError,
      onCancelled: _onExportLogsCancelled,
    );

    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      message: context.ln.exportingLogs,
      snackBarId: _exportProgressSnackBarId,
      duration: const Duration(minutes: 1),
    );
  }

  void _onExportLogsError() {
    if (!mounted) {
      return;
    }

    context.hideSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      snackBarId: _exportProgressSnackBarId,
    );
    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      message: context.ln.somethingWentWrongSnackbar,
    );
  }

  void _onExportLogsCancelled() {
    if (!mounted) {
      return;
    }

    context.hideSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      snackBarId: _exportProgressSnackBarId,
    );
    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      message: context.ln.exportCanceledSnackbar,
    );
  }

  void _showArchiveReadySnackBar(ExportLogsArchive archive) {
    if (!mounted) {
      return;
    }

    context.hideSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      snackBarId: _exportProgressSnackBarId,
    );
    context.showInfoSnackBar(
      messengerAspect: AppMessengerAspects.settings,
      message: context.ln.appLogsExportedSnackbar,
      snackBarId: _archiveReadySnackBarId,
      trailingActions: _isShareAvailableOnPlatform
          ? [
              TextButton(
                onPressed: () {
                  context.hideSnackBar(
                    messengerAspect: AppMessengerAspects.settings,
                    snackBarId: _archiveReadySnackBarId,
                  );
                  _controller.shareLogs(
                    subject: context.ln.downloadAppLogs,
                    chooserTitle: context.ln.share,
                    archive: archive,
                    onUnavailable: () => context.showInfoSnackBar(
                      messengerAspect: AppMessengerAspects.settings,
                      message: context.ln.somethingWentWrongSnackbar,
                    ),
                  );
                },
                child: Text(
                  context.ln.share,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: context.theme.snackBarTheme.actionTextColor,
                  ),
                ),
              ),
            ]
          : const [],
    );
  }
}
