import 'package:trusttunnel/data/repository/app_updating_repository.dart';
import 'package:trusttunnel/data/repository/auto_connect_on_launch_settings_repository.dart';
import 'package:trusttunnel/data/repository/deep_link_repository.dart';
import 'package:trusttunnel/data/repository/export_logs_repository.dart';
import 'package:trusttunnel/data/repository/kill_switch_settings_repository.dart';
import 'package:trusttunnel/data/repository/launch_at_login_repository.dart';
import 'package:trusttunnel/data/repository/locale_name_repository.dart';
import 'package:trusttunnel/data/repository/locale_repository.dart';
import 'package:trusttunnel/data/repository/logging_settings_repository.dart';
import 'package:trusttunnel/data/repository/open_main_window_on_login_repository.dart';
import 'package:trusttunnel/data/repository/routing_repository.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/data/repository/settings_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/data/repository/vpn_repository.dart';
import 'package:trusttunnel/di/model/dependency_factory.dart';

abstract class RepositoryFactory {
  AppUpdatingRepository get appUpdatingRepository;

  ServerRepository get serverRepository;

  SettingsRepository get settingsRepository;

  RoutingRepository get routingRepository;

  SubscriptionRepository get subscriptionRepository;

  VpnRepository get vpnRepository;

  DeepLinkRepository get deepLinkRepository;

  LocaleRepository get localeRepository;

  LocaleNameRepository get localeNameRepository;

  LoggingSettingsRepository get loggingSettingsRepository;

  ExportLogsRepository get exportLogsRepository;

  LaunchAtLoginRepository get launchAtLoginRepository;

  OpenMainWindowOnLoginRepository get openMainWindowOnLoginRepository;

  AutoConnectOnLaunchSettingsRepository get autoConnectOnLaunchSettingsRepository;

  KillSwitchSettingsRepository get killSwitchSettingsRepository;
}

class RepositoryFactoryImpl implements RepositoryFactory {
  final DependencyFactory _dependencyFactory;

  RepositoryFactoryImpl({
    required this._dependencyFactory,
  });

  AppUpdatingRepository? _appUpdatingRepository;

  ServerRepository? _serverRepository;

  SettingsRepository? _settingsRepository;

  RoutingRepository? _routingRepository;

  SubscriptionRepository? _subscriptionRepository;

  VpnRepository? _vpnRepository;

  DeepLinkRepository? _deepLinkRepository;

  LocaleRepository? _localeRepository;

  LocaleNameRepository? _localeNameRepository;

  LoggingSettingsRepository? _loggingSettingsRepository;

  ExportLogsRepository? _exportLogsRepository;

  LaunchAtLoginRepository? _launchAtLoginRepository;

  OpenMainWindowOnLoginRepository? _openMainWindowOnLoginRepository;

  AutoConnectOnLaunchSettingsRepository? _autoConnectOnLaunchSettingsRepository;

  KillSwitchSettingsRepository? _killSwitchSettingsRepository;

  @override
  AppUpdatingRepository get appUpdatingRepository => _appUpdatingRepository ??= AppUpdatingRepositoryImpl(
    releasesDataSource: _dependencyFactory.releasesDataSource,
    localDataSource: _dependencyFactory.appUpdatesLocalDataSource,
    installationDataSourceProvider: () => _dependencyFactory.appUpdateInstallationDataSource,
  );

  @override
  ServerRepository get serverRepository => _serverRepository ??= ServerRepositoryImpl(
    serverDataSource: _dependencyFactory.serverDataSource,
    savedSubscriptionDataSource: _dependencyFactory.savedSubscriptionDataSource,
    certificateDataSource: _dependencyFactory.certificateDataSource,
  );

  @override
  SettingsRepository get settingsRepository => _settingsRepository ??= SettingsRepositoryImpl(
    settingsDataSource: _dependencyFactory.settingsDataSource,
  );

  @override
  RoutingRepository get routingRepository => _routingRepository ??= RoutingRepositoryImpl(
    routingDataSource: _dependencyFactory.routingDataSource,
  );

  @override
  SubscriptionRepository get subscriptionRepository => _subscriptionRepository ??= SubscriptionRepositoryImpl(
    dataSource: _dependencyFactory.subscriptionDataSource,
    refreshSettingsDataSource: _dependencyFactory.subscriptionRefreshSettingsDataSource,
  );

  @override
  VpnRepository get vpnRepository => _vpnRepository ??= VpnRepositoryImpl(
    vpnDataSource: _dependencyFactory.vpnDataSource,
    vpnProfileServerDataSource: _dependencyFactory.vpnProfileServerDataSource,
  );

  @override
  DeepLinkRepository get deepLinkRepository => _deepLinkRepository ??= DeepLinkRepositoryImpl(
    deepLinkDataSource: _dependencyFactory.deepLinkDataSource,
  );

  @override
  LocaleRepository get localeRepository => _localeRepository ??= LocaleRepositoryImpl(
    settingsDataSource: _dependencyFactory.localeSettingsDataSource,
  );

  @override
  LocaleNameRepository get localeNameRepository => _localeNameRepository ??= LocaleNameRepositoryImpl(
    dataSource: _dependencyFactory.localeNameDataSource,
  );

  @override
  LoggingSettingsRepository get loggingSettingsRepository =>
      _loggingSettingsRepository ??= LoggingSettingsRepositoryImpl(
        dataSource: _dependencyFactory.loggingSettingsDataSource,
      );

  @override
  ExportLogsRepository get exportLogsRepository => _exportLogsRepository ??= ExportLogsRepositoryImpl(
    localSource: _dependencyFactory.exportLogsLocalSource,
  );

  @override
  LaunchAtLoginRepository get launchAtLoginRepository => _launchAtLoginRepository ??= LaunchAtLoginRepositoryImpl(
    dataSource: _dependencyFactory.launchAtLoginDataSource,
  );

  @override
  OpenMainWindowOnLoginRepository get openMainWindowOnLoginRepository =>
      _openMainWindowOnLoginRepository ??= OpenMainWindowOnLoginRepositoryImpl(
        dataSource: _dependencyFactory.openMainWindowOnLoginDataSource,
      );

  @override
  KillSwitchSettingsRepository get killSwitchSettingsRepository =>
      _killSwitchSettingsRepository ??= KillSwitchSettingsRepositoryImpl(
        dataSource: _dependencyFactory.killSwitchSettingsDataSource,
      );

  @override
  AutoConnectOnLaunchSettingsRepository get autoConnectOnLaunchSettingsRepository =>
      _autoConnectOnLaunchSettingsRepository ??= AutoConnectOnLaunchSettingsRepositoryImpl(
        dataSource: _dependencyFactory.autoConnectOnLaunchSettingsDataSource,
      );
}
