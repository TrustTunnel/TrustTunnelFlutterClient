import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/routing_profile.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/vpn_configuration_log_level.dart';

@immutable
final class VpnConfiguration {
  final Server server;
  final RoutingProfile routingProfile;
  final List<String> excludedRoutes;
  final VpnConfigurationLogLevel logLevel;
  final bool killSwitchEnabled;

  VpnConfiguration({
    required Server server,
    required RoutingProfile routingProfile,
    required List<String> excludedRoutes,
    required this.logLevel,
    required this.killSwitchEnabled,
  }) : server = server.copyWith(
         serverData: server.serverData.copyWith(
           // Selection and subscription metadata do not affect the VPN connection.
           selected: false,
           subscriptionUrl: const ValueData(null),
           subscriptionLastFetchedAt: const ValueData(null),
           dnsServers: List.unmodifiable(server.serverData.dnsServers),
         ),
       ),
       routingProfile = routingProfile.copyWith(
         data: routingProfile.data.copyWith(
           bypassRules: List.unmodifiable(routingProfile.data.bypassRules),
           vpnRules: List.unmodifiable(routingProfile.data.vpnRules),
         ),
       ),
       excludedRoutes = List.unmodifiable(excludedRoutes);

  @override
  int get hashCode => Object.hashAll([
    server,
    routingProfile,
    Object.hashAll(excludedRoutes),
    logLevel,
    killSwitchEnabled,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VpnConfiguration &&
          server == other.server &&
          routingProfile == other.routingProfile &&
          listEquals(excludedRoutes, other.excludedRoutes) &&
          logLevel == other.logLevel &&
          killSwitchEnabled == other.killSwitchEnabled;
}
