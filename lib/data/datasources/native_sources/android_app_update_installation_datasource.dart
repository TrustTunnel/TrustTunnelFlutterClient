import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:trusttunnel/data/datasources/app_update_installation_datasource.dart';
import 'package:trusttunnel/data/model/app_update_installation_mode.dart';
import 'package:trusttunnel/data/model/app_update_installation_result_data.dart';
import 'package:trusttunnel/data/model/downloaded_installer_bundle_data.dart';

final class AndroidAppUpdateInstallationDataSource implements AppUpdateInstallationDataSource {
  static const MethodChannel _channel = MethodChannel('trusttunnel/android_update');

  AndroidAppUpdateInstallationDataSource()
    : assert(
        defaultTargetPlatform == TargetPlatform.android,
        'Android app updates are supported only on Android',
      );

  @override
  Future<AppUpdateInstallationMode> readInstallationMode() async => AppUpdateInstallationMode.versionReconciliation;

  @override
  Future<String> createOperationId() async {
    final Random random = Random.secure();

    return List<int>.generate(
      16,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  Future<void> launchInstaller(DownloadedInstallerBundleData bundle, String operationId) =>
      _channel.invokeMethod<void>('launchInstaller', {
        'path': bundle.path,
        'operation': operationId,
        'version': bundle.update.version.toString(),
        'sha256': bundle.update.sha256,
        'size': bundle.update.size,
      });

  /// The system package installer reports no result to the application.
  /// The outcome is reconciled from the installed version on the next start.
  @override
  Future<AppUpdateInstallationResultData?> readInstallationResult() async => null;

  @override
  Future<String?> readInstallSource() => _channel.invokeMethod<String>('getInstallSource');
}
