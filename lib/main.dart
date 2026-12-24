import 'dart:async';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Router;
import 'package:trusttunnel/common/logging/app_logger.dart';
import 'package:trusttunnel/common/logging/extensions/db_logger_extension.dart';
import 'package:trusttunnel/common/logging/extensions/global_error_logger_extension.dart';
import 'package:trusttunnel/common/logging/extensions/vpn_logger_extension.dart';
import 'package:trusttunnel/di/model/initialization_helper.dart';
import 'package:trusttunnel/di/widgets/dependency_scope.dart';
import 'package:trusttunnel/feature/app/app.dart';
import 'package:trusttunnel/feature/app/controller/windows_app_window_controller.dart';
import 'package:trusttunnel/feature/deep_link/deep_link_scope.dart';
import 'package:trusttunnel/feature/routing/routing/widgets/scope/routing_scope.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope.dart';
import 'package:trusttunnel/feature/settings/app_logging/widgets/scope/app_logging_scope.dart';
import 'package:trusttunnel/feature/settings/app_version_and_updating/widgets/scope/app_version_and_updating_scope.dart';
import 'package:trusttunnel/feature/settings/excluded_routes/widgets/scope/excluded_routes_scope.dart';
import 'package:trusttunnel/feature/settings/kill_switch/widgets/scope/kill_switch_scope.dart';
import 'package:trusttunnel/feature/settings/launch_and_connection/widgets/auto_connect_on_launch_settings_scope.dart';
import 'package:trusttunnel/feature/settings/locale/widgets/scope/locale_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';

Future<void> main() async {
  final logger = AppLogger(
    extensions: [
      GlobalErrorLoggerExtension(),
      VpnLoggerExtension(),
      DBLoggerExtension(),
    ],
  );

  void dispatchError(Object error, StackTrace? stackTrace) =>
      logger.extension<GlobalErrorLoggerExtension>()?.onUncaughtError(error, stackTrace);

  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      _applyGlobalErrorHandling(dispatchError);

      try {
        final initializationHelper = await const InitializationHelperIo().init();

        runApp(
          DependencyScope(
            dependenciesFactory: initializationHelper.dependenciesFactory,
            repositoryFactory: initializationHelper.repositoryFactory,
            child: LocaleScope(
              initialSelectedLocaleType: initializationHelper.initialSelectedLocaleType,
              child: AppLoggingScope(
                child: RoutingScope(
                  child: ExcludedRoutesScope(
                    child: KillSwitchScope(
                      initialEnabled: initializationHelper.initialKillSwitchEnabled,
                      child: ServersScope(
                        child: VpnScope(
                          appWindowControllerProvider: () =>
                              initializationHelper.dependenciesFactory.appWindowController,
                          vpnRepository: initializationHelper.repositoryFactory.vpnRepository,
                          initialState: initializationHelper.initialVpnState,
                          savedVpnProfileServerId: initializationHelper.savedVpnProfileServerId,
                          child: AppVersionAndUpdatingScope(
                            appUpdateSupport: initializationHelper.appUpdateSupport,
                            child: const AutoConnectOnLaunchSettingsScope(
                              child: DeepLinkScope(
                                child: App(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      } catch (error, stackTrace) {
        if (defaultTargetPlatform == TargetPlatform.windows) {
          await WindowsAppWindowController.failLaunch(error, stackTrace);
        } else {
          rethrow;
        }
      }
    },
    zoneValues: {
      Logger.loggerKey: logger,
    },
    dispatchError,
  );
}

void _applyGlobalErrorHandling(void Function(Object error, StackTrace? stackTrace) handleError) {
  FlutterError.onError = (details) {
    if (!details.silent) {
      handleError(details.exception, details.stack);
    }
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    handleError(error, stackTrace);

    return true;
  };
}
