import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/logging/enum/logging_level.dart';
import 'package:trusttunnel/common/logging/enum/logging_security_type.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/vpn_configuration_log_level.dart';
import 'package:trusttunnel/feature/routing/routing/widgets/scope/routing_scope_controller.dart';
import 'package:trusttunnel/feature/server/servers/widget/scope/servers_scope_controller.dart';
import 'package:trusttunnel/feature/settings/app_logging/widgets/scope/app_logging_scope_controller.dart';
import 'package:trusttunnel/feature/settings/excluded_routes/widgets/scope/excluded_routes_scope_controller.dart';
import 'package:trusttunnel/feature/settings/kill_switch/widgets/scope/kill_switch_scope_controller.dart';
import 'package:trusttunnel/feature/vpn/models/vpn_configuration.dart';

/// Reads saved VPN settings without caching state or owning the controllers.
final class VpnConfigurationSources implements Listenable {
  final ServersScopeController _serversScopeController;
  final RoutingScopeController _routingScopeController;
  final AppLoggingScopeController _appLoggingScopeController;
  final ExcludedRoutesScopeController _excludedRoutesScopeController;
  final KillSwitchScopeController? _killSwitchScopeController;
  final Listenable _sources;

  /// Combines the VPN settings sources. Pass `null` for [killSwitchScopeController]
  /// on platforms without a Kill Switch setting.
  VpnConfigurationSources({
    required ServersScopeController serversScopeController,
    required RoutingScopeController routingScopeController,
    required AppLoggingScopeController appLoggingScopeController,
    required ExcludedRoutesScopeController excludedRoutesScopeController,
    required KillSwitchScopeController? killSwitchScopeController,
  }) : _serversScopeController = serversScopeController,
       _routingScopeController = routingScopeController,
       _appLoggingScopeController = appLoggingScopeController,
       _excludedRoutesScopeController = excludedRoutesScopeController,
       _killSwitchScopeController = killSwitchScopeController,
       _sources = Listenable.merge([
         serversScopeController,
         routingScopeController,
         appLoggingScopeController,
         excludedRoutesScopeController,
         killSwitchScopeController,
       ]);

  bool get loading =>
      _serversScopeController.loading ||
      _routingScopeController.loading ||
      _appLoggingScopeController.loading ||
      _excludedRoutesScopeController.loading ||
      (_killSwitchScopeController?.loading ?? false);

  bool get hasErrors =>
      _serversScopeController.error != null ||
      _routingScopeController.error != null ||
      _appLoggingScopeController.error != null ||
      _excludedRoutesScopeController.error != null;

  /// IDs affecting the subscription schedule, independent of selection and other edits.
  Set<String> get subscribedServerIds => {
    for (final server in servers)
      if (server.serverData.subscriptionUrl != null) server.id,
  };

  List<Server> get servers => _serversScopeController.servers;

  Server? get selectedServer => _serversScopeController.selectedServer;

  @override
  void addListener(VoidCallback listener) => _sources.addListener(listener);

  @override
  void removeListener(VoidCallback listener) => _sources.removeListener(listener);

  /// Checks the original server because VPN configurations omit subscription metadata.
  bool requiresEndpointLookup(String? serverId) =>
      servers.any((server) => server.id == serverId && server.serverData.subscriptionUrl != null);

  /// Uses the submitted configuration for a live session, falling back to a restored profile.
  ServerData? connectedServerEndpoint(String serverId, VpnConfiguration? submitted) {
    final configuration = submitted?.server.id == serverId ? submitted : configurationFor(serverId);

    return configuration?.server.serverData.subscriptionEndpoint;
  }

  /// Resolves saved settings, optionally using the pending subscription endpoint.
  VpnConfiguration? configurationFor(String? serverId, {ServerData? pendingEndpoint}) {
    final server = _serversScopeController.servers.firstWhereOrNull((server) => server.id == serverId);
    if (server == null) {
      return null;
    }
    final profile = _routingScopeController.routingList.firstWhereOrNull(
      (profile) => profile.id == server.serverData.routingProfileId,
    );
    if (profile == null) {
      return null;
    }

    return VpnConfiguration(
      server: pendingEndpoint == null
          ? server
          : server.copyWith(serverData: server.serverData.withSubscriptionEndpoint(pendingEndpoint)),
      routingProfile: profile,
      excludedRoutes: _excludedRoutesScopeController.initialExcludedRoutes,
      // Platforms without a configurable Kill Switch keep the native default.
      killSwitchEnabled: _killSwitchScopeController?.enabled ?? true,
      logLevel: switch (_appLoggingScopeController.securityType) {
        LoggingSecurityType.stripped => VpnConfigurationLogLevel.error,
        LoggingSecurityType.full => switch (_appLoggingScopeController.loggingLevel) {
          LoggingLevel.defaultLevel => VpnConfigurationLogLevel.info,
          LoggingLevel.debug => VpnConfigurationLogLevel.debug,
        },
      },
    );
  }
}
