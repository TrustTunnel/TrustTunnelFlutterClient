import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trusttunnel/common/constants/app_constants.dart';
import 'package:trusttunnel/common/constants/app_update_constants.dart';
import 'package:trusttunnel/common/controller/controller/controller.dart';
import 'package:trusttunnel/common/logging/app_logger.dart';
import 'package:trusttunnel/common/logging/enum/logging_level.dart';
import 'package:trusttunnel/common/logging/enum/logging_security_type.dart';
import 'package:trusttunnel/common/logging/observers/logging_controller_observer.dart';
import 'package:trusttunnel/common/logging/sanitizer/log_sanitizer.dart';
import 'package:trusttunnel/common/logging/utils/containment_file_util.dart';
import 'package:trusttunnel/common/models/app_update_support.dart';
import 'package:trusttunnel/common/platform/windows/protocol_command_builder.dart';
import 'package:trusttunnel/common/platform/windows/win32_protocol_registration_store.dart';
import 'package:trusttunnel/common/platform/windows/windows_protocol_handler.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/data/repository/logging_settings_repository.dart';
import 'package:trusttunnel/di/model/dependency_factory.dart';
import 'package:trusttunnel/di/model/initialization_result.dart';
import 'package:trusttunnel/di/model/repository_factory.dart';
import 'package:trusttunnel/feature/app/controller/windows_app_window_controller.dart';
import 'package:trusttunnel/feature/settings/kill_switch/domain/service/kill_switch_service.dart';

abstract class InitializationHelper {
  const InitializationHelper();

  Future<InitializationResult> init();
}

class InitializationHelperIo extends InitializationHelper {
  const InitializationHelperIo();

  @override
  Future<InitializationResult> init() async {
    final bindings = WidgetsFlutterBinding.ensureInitialized();
    FlutterNativeSplash.preserve(widgetsBinding: bindings);
    await _updateDeviceOrientation();

    BaseController.observer = const LoggingControllerObserver();

    final SharedPreferences sharedPreferences = await SharedPreferences.getInstance();

    final String path;

    path = await ContainmentFileUtil.getPlatformContainmentDirectoryPath(
      'log',
      appName: 'TrustTunnel',
      directoryName: 'Logs',
    );

    final logStorage = FileLogStorage();

    final fileAppender = FileLogAppender(
      logStorage: logStorage,
      filePath: path,
      rotationFileController: RotationFileController(
        containmentDaysDuration: 7,
        rotationSizeLimit: 1024 * 1024 * 30,
        rotationFileLimit: 1024 * 1024 * 3,
        rotationPrefixDateFormat: 'yyyy_MM_dd',
      ),
    );

    final dependenciesFactory = DependencyFactoryImpl(
      sharedPreferences: sharedPreferences,
      fileLogAppender: fileAppender,
      logStorage: logStorage,
    );

    if (defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.windows) {
      await dependenciesFactory.appWindowController.configureMainWindow(
        minimumWindowSize: const Size(905, 680),
        defaultWindowSize: const Size(1024, 768),
        isDebugMode: kDebugMode,
      );
    }

    final repositoryFactory = RepositoryFactoryImpl(
      dependencyFactory: dependenciesFactory,
    );

    await _configureLogging(
      repositoryFactory.loggingSettingsRepository,
      dependenciesFactory,
    );

    logger.logInfo(
      'App initialization started',
      additionalTags: ['app', 'initialization'],
    );

    try {
      await dependenciesFactory.exportLogsLocalSource.clearTempFiles();
    } catch (error, stackTrace) {
      logger.logError(
        'Unable to clear temporary log exports',
        error: error,
        stackTrace: stackTrace,
        additionalTags: ['app', 'initialization'],
      );
    }

    final initialKillSwitchEnabled = await _loadInitialKillSwitchEnabled(repositoryFactory);
    final initialVpnState = await repositoryFactory.vpnRepository.requestState();
    final savedVpnProfileServerId = initialVpnState == VpnState.connected
        ? await repositoryFactory.vpnRepository.getSavedVpnProfileServerId()
        : null;
    final bool installedFromGooglePlay = await _isInstalledFromGooglePlay(dependenciesFactory);
    final AppUpdateSupport appUpdateSupport = AppUpdateSupport(
      platform: AppUpdatePlatform.current,
      installedFromGooglePlay: installedFromGooglePlay,
    );

    final initialSelectedLocaleType = await repositoryFactory.localeRepository.getSelectedLocaleType();

    if (defaultTargetPlatform == TargetPlatform.windows) {
      final appWindowController = dependenciesFactory.appWindowController as WindowsAppWindowController;
      // Setup can request exit even when launched outside the app.
      await appWindowController.initializeInstallerExitHandler();
      await _registerUrlScheme();
    }

    FlutterNativeSplash.remove();

    logger.logInfo(
      'App initialization completed',
      additionalTags: ['app', 'initialization'],
    );

    return InitializationResult(
      dependenciesFactory: dependenciesFactory,
      repositoryFactory: repositoryFactory,
      initialVpnState: initialVpnState,
      initialKillSwitchEnabled: initialKillSwitchEnabled,
      savedVpnProfileServerId: savedVpnProfileServerId,
      initialSelectedLocaleType: initialSelectedLocaleType,
      appUpdateSupport: appUpdateSupport,
    );
  }

  Future<bool> _loadInitialKillSwitchEnabled(RepositoryFactory repositoryFactory) async {
    if (!KillSwitchService.isAvailable(defaultTargetPlatform)) {
      return true;
    }

    try {
      return await repositoryFactory.killSwitchSettingsRepository.isEnabled();
    } catch (error, stackTrace) {
      logger.logWarning(
        'Using the enabled default after failing to read the Kill Switch setting',
        error: error,
        stackTrace: stackTrace,
        additionalTags: ['app', 'initialization'],
      );

      return true;
    }
  }

  /// Resolves whether Google Play owns updates for this installation.
  ///
  /// In-app updates are implemented only for Windows and Android, and only
  /// Android can be distributed through Google Play, so other platforms skip
  /// the asynchronous install-source check.
  Future<bool> _isInstalledFromGooglePlay(DependencyFactory dependenciesFactory) async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }

    try {
      final String? installSource = await dependenciesFactory.appUpdateInstallationDataSource.readInstallSource();

      return installSource == AppUpdateConstants.googlePlayPackageName;
    } catch (error, stackTrace) {
      logger.logWarning(
        'Unable to determine the application install source',
        error: error,
        stackTrace: stackTrace,
        additionalTags: ['app', 'initialization', 'update'],
      );

      return false;
    }
  }

  Future<void> _configureLogging(
    LoggingSettingsRepository loggingSettingsRepository,
    DependencyFactoryImpl dependenciesFactory,
  ) async {
    final loggingSettings = await Future.wait([
      loggingSettingsRepository.getLoggingLevel(),
      loggingSettingsRepository.getSecurityType(),
    ]);

    final loggingLevel = loggingSettings[0] as LoggingLevel;
    final securityType = loggingSettings[1] as LoggingSecurityType;

    (logger as AppLogger).updateSettings(
      loggingLevel: loggingLevel,
      sanitizer: LogSanitizer(
        securityType: securityType,
      ),
    );

    ConsoleLogAppender().attachToLogger(logger);
    dependenciesFactory.fileLogAppender.attachToLogger(logger);

    logger.logInfo(
      'Logger configured with level: $loggingLevel and security type: $securityType',
      additionalTags: ['app', 'initialization'],
    );
  }

  /// Registers the application as the handler of the deep link scheme.
  /// Use for Windows platform only.
  Future<void> _registerUrlScheme() async {
    assert(defaultTargetPlatform == TargetPlatform.windows, 'URL scheme registration is only supported on Windows');

    try {
      await WindowsProtocolHandler(
        store: const Win32ProtocolRegistrationStore(),
        commandBuilder: const ProtocolCommandBuilder(),
        executable: Platform.resolvedExecutable,
        description: 'URL:${AppConstants.appName} Protocol',
      ).register(AppConstants.deepLinkScheme);

      logger.logInfo(
        'Registered ${AppConstants.deepLinkScheme}:// URL scheme',
        additionalTags: ['app', 'initialization', 'deep link'],
      );
    } catch (error, stackTrace) {
      logger.logWarning(
        'Unable to register ${AppConstants.deepLinkScheme}:// URL scheme',
        error: error,
        stackTrace: stackTrace,
        additionalTags: ['app', 'initialization', 'deep link'],
      );
    }
  }

  Future<void> _updateDeviceOrientation() async {
    final isWideScreen = PlatformDispatcher.instance.views.every(
      (view) => (view.physicalSize.shortestSide / view.devicePixelRatio) >= 600,
    );
    final legalOrientations = [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      if (isWideScreen) ...[
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
    ];

    await SystemChrome.setPreferredOrientations(legalOrientations);
  }
}
