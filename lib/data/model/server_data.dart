import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/data/model/certificate.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/tls_fingerprint.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';

/// {@template server}
/// A fully resolved VPN server configuration used by the app.
///
/// `Server` combines server connection credentials and transport parameters
/// with the associated []. This is a convenient domain model for
/// UI and business logic where you need both server details and routing rules
/// in one place.
///
/// Instances are immutable and use value-based equality.
/// {@endtemplate}
@immutable
class ServerData {
  /// User-visible server name.
  final String name;

  /// Server IP address (usually IPv4/IPv6 literal as stored by the app).
  final String ipAddress;

  /// Server host name used for TLS (SNI / certificate verification).
  final String domain;

  /// Username used for authentication.
  final String username;

  /// Password used for authentication.
  final String password;

  /// Transport protocol used to communicate with the server.
  final VpnProtocol vpnProtocol;

  /// TLS ClientHello fingerprint used when connecting to the server.
  final TlsFingerprint tlsFingerprint;

  /// DNS upstream addresses associated with this server.
  ///
  /// The list is expected to be treated as immutable by callers.
  final List<String> dnsServers;

  /// Routing profile applied when connecting to this server.
  final String routingProfileId;

  /// Whether this server is marked as the currently selected one.
  final bool selected;

  final Certificate? certificate;

  final bool ipv6;

  final String? tlsPrefix;

  final TlsAuthenticationType tlsAuthenticationType;

  final String? clientRandomAuthKey;

  final String? customSni;

  /// The request URL for a subscribed server.
  final SubscriptionUrl? subscriptionUrl;

  /// The time of the last successful refresh in UTC.
  final DateTime? subscriptionLastFetchedAt;

  /// Whether the endpoint skips TLS certificate verification.
  final bool skipVerification;

  /// Whether the endpoint uses anti-DPI measures.
  final bool antiDpi;

  /// {@macro server}
  const ServerData({
    required this.name,
    required this.ipAddress,
    required this.domain,
    required this.username,
    required this.password,
    required this.vpnProtocol,
    required this.dnsServers,
    required this.routingProfileId,
    required this.ipv6,
    this.certificate,
    this.tlsPrefix,
    this.tlsAuthenticationType = TlsAuthenticationType.clientRandom,
    this.clientRandomAuthKey,
    this.customSni,
    this.subscriptionUrl,
    this.subscriptionLastFetchedAt,
    this.skipVerification = false,
    this.antiDpi = false,
    this.selected = false,
    this.tlsFingerprint = TlsFingerprint.chrome,
  });

  const ServerData.empty({
    this.name = '',
    this.ipAddress = '',
    this.domain = '',
    this.username = '',
    this.password = '',
    this.vpnProtocol = VpnProtocol.http2,
    this.dnsServers = const [],
    this.routingProfileId = '',
    this.ipv6 = true,
    this.certificate,
    this.tlsPrefix,
    this.tlsAuthenticationType = TlsAuthenticationType.clientRandom,
    this.clientRandomAuthKey,
    this.customSni,
    this.subscriptionUrl,
    this.subscriptionLastFetchedAt,
    this.skipVerification = false,
    this.antiDpi = false,
    this.selected = false,
    this.tlsFingerprint = TlsFingerprint.chrome,
  });

  @override
  int get hashCode => Object.hashAll([
    name.trim(),
    ipAddress,
    domain,
    username,
    password,
    vpnProtocol,
    tlsFingerprint,
    Object.hashAll(dnsServers),
    routingProfileId,
    selected,
    certificate,
    ipv6,
    tlsPrefix,
    tlsAuthenticationType,
    clientRandomAuthKey,
    customSni,
    subscriptionUrl,
    subscriptionLastFetchedAt,
    skipVerification,
    antiDpi,
  ]);

  /// Only the fields controlled by a subscription, normalized for version comparisons.
  ServerData get subscriptionEndpoint => copyWith(
    name: '',
    dnsServers: const [],
    routingProfileId: '',
    selected: false,
    subscriptionUrl: const ValueData(null),
    subscriptionLastFetchedAt: const ValueData(null),
    customSni: ValueData(customSni ?? ''),
    tlsPrefix: ValueData(tlsAuthenticationType == TlsAuthenticationType.clientRandom ? tlsPrefix ?? '' : ''),
    clientRandomAuthKey: ValueData(
      tlsAuthenticationType == TlsAuthenticationType.clientRandomAuthKey ? clientRandomAuthKey ?? '' : '',
    ),
  );

  @override
  String toString() =>
      'ServerData('
      'name: $name, '
      'ipAddress: $ipAddress, '
      'domain: $domain, '
      'customSni: $customSni, '
      'vpnProtocol: $vpnProtocol, '
      'tlsFingerprint: $tlsFingerprint, '
      'dnsServers: $dnsServers, '
      'routingProfile: $routingProfileId, '
      'selected: $selected,'
      'ipv6: $ipv6,'
      'tlsPrefix: $tlsPrefix,'
      'tlsAuthenticationType: $tlsAuthenticationType,'
      'certificate: ${certificate != null},'
      ')';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }

    return other is ServerData &&
        other.name.trim() == name.trim() &&
        other.ipAddress == ipAddress &&
        other.domain == domain &&
        other.username == username &&
        other.password == password &&
        other.vpnProtocol == vpnProtocol &&
        other.tlsFingerprint == tlsFingerprint &&
        listEquals(other.dnsServers, dnsServers) &&
        other.routingProfileId == routingProfileId &&
        other.selected == selected &&
        other.ipv6 == ipv6 &&
        other.tlsPrefix == tlsPrefix &&
        other.tlsAuthenticationType == tlsAuthenticationType &&
        other.clientRandomAuthKey == clientRandomAuthKey &&
        other.certificate == certificate &&
        other.customSni == customSni &&
        other.subscriptionUrl == subscriptionUrl &&
        other.subscriptionLastFetchedAt == subscriptionLastFetchedAt &&
        other.skipVerification == skipVerification &&
        other.antiDpi == antiDpi;
  }

  /// Applies [endpoint] without changing local settings, selection or the subscription URL.
  ///
  /// Pending endpoints have no timestamp and retain the last successful fetch time.
  ServerData withSubscriptionEndpoint(ServerData endpoint) => endpoint.copyWith(
    name: name,
    dnsServers: dnsServers,
    routingProfileId: routingProfileId,
    selected: selected,
    subscriptionUrl: ValueData(subscriptionUrl),
    subscriptionLastFetchedAt: ValueData(endpoint.subscriptionLastFetchedAt ?? subscriptionLastFetchedAt),
  );

  /// Returns the configuration shared through a static server link.
  ServerData withServerLinkDefaults() => copyWith(skipVerification: false, antiDpi: false);

  /// Creates a copy of this server with the given fields replaced.
  ///
  /// Fields that are not provided retain their original values.
  ServerData copyWith({
    String? name,
    String? ipAddress,
    String? domain,
    String? username,
    String? password,
    VpnProtocol? vpnProtocol,
    TlsFingerprint? tlsFingerprint,
    List<String>? dnsServers,
    String? routingProfileId,
    bool? selected,
    bool? ipv6,
    ValueData<Certificate>? certificate,
    ValueData<String>? tlsPrefix,
    TlsAuthenticationType? tlsAuthenticationType,
    ValueData<String>? clientRandomAuthKey,
    ValueData<String>? customSni,
    ValueData<SubscriptionUrl>? subscriptionUrl,
    ValueData<DateTime>? subscriptionLastFetchedAt,
    bool? skipVerification,
    bool? antiDpi,
  }) => ServerData(
    name: name ?? this.name,
    ipAddress: ipAddress ?? this.ipAddress,
    domain: domain ?? this.domain,
    username: username ?? this.username,
    password: password ?? this.password,
    vpnProtocol: vpnProtocol ?? this.vpnProtocol,
    tlsFingerprint: tlsFingerprint ?? this.tlsFingerprint,
    dnsServers: dnsServers ?? this.dnsServers,
    routingProfileId: routingProfileId ?? this.routingProfileId,
    selected: selected ?? this.selected,
    ipv6: ipv6 ?? this.ipv6,
    certificate: certificate != null ? certificate.value : this.certificate,
    tlsPrefix: tlsPrefix != null ? tlsPrefix.value : this.tlsPrefix,
    tlsAuthenticationType: tlsAuthenticationType ?? this.tlsAuthenticationType,
    clientRandomAuthKey: clientRandomAuthKey != null ? clientRandomAuthKey.value : this.clientRandomAuthKey,
    customSni: customSni != null ? customSni.value : this.customSni,
    subscriptionUrl: subscriptionUrl != null ? subscriptionUrl.value : this.subscriptionUrl,
    subscriptionLastFetchedAt: subscriptionLastFetchedAt != null
        ? subscriptionLastFetchedAt.value
        : this.subscriptionLastFetchedAt,
    skipVerification: skipVerification ?? this.skipVerification,
    antiDpi: antiDpi ?? this.antiDpi,
  );
}
