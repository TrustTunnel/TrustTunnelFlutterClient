import 'dart:convert';

import 'package:trusttunnel/common/utils/routing_profile_utils.dart';
import 'package:trusttunnel/common/utils/tls_profile_encoder.dart';
import 'package:trusttunnel/data/model/certificate.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';
import 'package:vpn_plugin/models/endpoint.dart';
import 'package:vpn_plugin/models/upstream_protocol.dart';

/// Converts the plugin endpoint to server data with the default routing profile.
final class ServerEndpointDecoder extends Converter<Endpoint, ServerData> {
  const ServerEndpointDecoder();

  @override
  ServerData convert(Endpoint endpoint) => ServerData(
    name: endpoint.name,
    ipAddress: endpoint.addresses.firstOrNull ?? '',
    domain: endpoint.hostName,
    username: endpoint.username,
    password: endpoint.password,
    vpnProtocol: endpoint.upStreamProtocol == UpStreamProtocol.http2 ? VpnProtocol.http2 : VpnProtocol.quic,
    tlsFingerprint: const TlsProfileDecoder().convert(endpoint.tlsProfile),
    dnsServers: endpoint.dnsUpStreams,
    routingProfileId: RoutingProfileUtils.defaultRoutingProfileId,
    ipv6: endpoint.hasIpv6,
    tlsPrefix: endpoint.clientRandom,
    tlsAuthenticationType: endpoint.clientRandomAuthKey.isNotEmpty
        ? TlsAuthenticationType.clientRandomAuthKey
        : TlsAuthenticationType.clientRandom,
    clientRandomAuthKey: endpoint.clientRandomAuthKey,
    certificate: endpoint.certificate.isEmpty
        ? null
        : Certificate(
            name: 'certificate.pem',
            data: endpoint.certificate,
          ),
    customSni: endpoint.customSni,
    skipVerification: endpoint.skipVerification,
    antiDpi: endpoint.antiDpi,
  );
}
