import 'dart:convert';

import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_endpoint_decoder.dart';
import 'package:trusttunnel/common/utils/server_endpoint_encoder.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:vpn_plugin/domain/configuration_codec.dart';
import 'package:vpn_plugin/models/endpoint.dart';
import 'package:vpn_plugin/models/ini_document.dart';
import 'package:vpn_plugin/models/tls_profile.dart';
import 'package:vpn_plugin/models/upstream_protocol.dart';

/// Serializes the fields owned by a subscription, including certificate data.
final class SubscriptionEndpointCodec extends Codec<ServerData, String> {
  static const String _subscriptionSection = 'endpoint.subscription';

  static const String _urlKey = 'url';

  static const String _timeKey = 'last_fetched_at';

  const SubscriptionEndpointCodec();

  @override
  Converter<ServerData, String> get encoder => const _SubscriptionEndpointEncoder();
  @override
  Converter<String, ServerData> get decoder => const _SubscriptionEndpointDecoder();

  /// Decodes native link TOML, retaining subscription settings when present.
  ///
  /// Ordinary links always use certificate verification and disable anti-DPI.
  ServerData decodeLink(String toml) {
    final IniDocument document = IniDocument.parse(toml);
    final IniSection endpointSection = document.section(ConfigurationCodecKeys.endpointSection);
    final String? url =
        endpointSection.getString('subscription_url') ?? document.section(_subscriptionSection).getString(_urlKey);
    final SubscriptionUrl? subscription = SubscriptionUrl.tryParse(url);
    if (url != null && subscription == null) {
      throw const FormatException('Invalid subscription URL');
    }

    final Endpoint endpoint = const EndpointDecoder().convert(document);
    const decoder = ServerEndpointDecoder();
    if (subscription == null) {
      if (endpoint.addresses.isEmpty) {
        throw const FormatException('Missing server address');
      }

      return decoder.convert(endpoint).withServerLinkDefaults();
    }

    final String name = endpointSection.getString(ConfigurationCodecKeys.name)?.trim() ?? '';
    if (name.isEmpty && !_hasStaticEndpointSettings(endpoint, endpointSection)) {
      return ServerData.empty(subscriptionUrl: subscription);
    }

    return decoder
        .convert(endpoint)
        .copyWith(
          name: name,
          subscriptionUrl: ValueData(subscription),
        );
  }

  /// Builds the SDK request with the subscription URL and optional fetch time.
  ///
  /// Throws [MissingSubscriptionUrlException] for an ordinary server.
  String encodeRequest(ServerData data) {
    final SubscriptionUrl? url = data.subscriptionUrl;
    if (url == null) {
      throw const MissingSubscriptionUrlException();
    }

    final IniDocument document = IniDocument();
    final IniSection section = document.section(_subscriptionSection)..setString(_urlKey, url.requestUri.toString());
    final DateTime? lastFetchedAt = data.subscriptionLastFetchedAt;
    if (lastFetchedAt != null) {
      section.setString(_timeKey, lastFetchedAt.toUtc().toIso8601String());
    }

    final ServerData endpointData = data.copyWith(
      subscriptionUrl: const ValueData(null),
      subscriptionLastFetchedAt: const ValueData(null),
    );
    final String endpointToml;
    if (endpointData == const ServerData.empty()) {
      endpointToml = (IniDocument()..section(ConfigurationCodecKeys.endpointSection)).toString();
    } else {
      endpointToml = const EndpointEncoder().convert(const ServerEndpointEncoder().convert(endpointData));
    }

    return '$endpointToml$document';
  }

  /// Merges an SDK response with the original URL and fallback values from [data].
  ///
  /// Throws [SubscriptionRefreshException] for an incomplete endpoint.
  ServerData decodeResponse(String response, ServerData data) {
    final IniDocument updated = IniDocument.parse(response);
    final Endpoint endpoint = const EndpointDecoder().convert(updated);
    if (endpoint.addresses.isEmpty || endpoint.hostName.isEmpty) {
      throw const SubscriptionRefreshException();
    }

    final String? reportedTime = updated.section(_subscriptionSection).getString(_timeKey);
    final DateTime? fetchedAt = DateTime.tryParse(reportedTime ?? '')?.toUtc();
    final DateTime refreshedAt = fetchedAt == null || fetchedAt == data.subscriptionLastFetchedAt
        ? DateTime.now().toUtc()
        : fetchedAt;
    // The SDK preserves local name and DNS when merging the first response too.
    final String? name = updated
        .section(ConfigurationCodecKeys.endpointSection)
        .getString(ConfigurationCodecKeys.name)
        ?.trim();
    final String fallbackName = data.name.trim().isEmpty ? endpoint.hostName : data.name;

    return const ServerEndpointDecoder()
        .convert(endpoint)
        .copyWith(
          name: name == null || name.isEmpty ? fallbackName : name,
          dnsServers: endpoint.dnsUpStreams.isEmpty ? data.dnsServers : endpoint.dnsUpStreams,
          subscriptionUrl: ValueData(data.subscriptionUrl),
          subscriptionLastFetchedAt: ValueData(refreshedAt),
        );
  }

  bool _hasStaticEndpointSettings(Endpoint endpoint, IniSection section) =>
      // The native decoder writes default fields even for a subscription-only link.
      endpoint.hostName.isNotEmpty ||
      endpoint.addresses.isNotEmpty ||
      endpoint.username.isNotEmpty ||
      endpoint.password.isNotEmpty ||
      endpoint.certificate.isNotEmpty ||
      endpoint.dnsUpStreams.isNotEmpty ||
      endpoint.clientRandom.isNotEmpty ||
      endpoint.clientRandomAuthKey.isNotEmpty ||
      endpoint.customSni.isNotEmpty ||
      endpoint.upStreamProtocol != UpStreamProtocol.http2 ||
      endpoint.tlsProfile != TlsProfile.chrome ||
      endpoint.skipVerification ||
      endpoint.antiDpi ||
      section.getBool(ConfigurationCodecKeys.hasIpv6) == false;
}

final class _SubscriptionEndpointEncoder extends Converter<ServerData, String> {
  const _SubscriptionEndpointEncoder();

  @override
  String convert(ServerData input) => const EndpointEncoder().convert(
    const ServerEndpointEncoder().convert(input.copyWith(name: '', dnsServers: const [])),
  );
}

final class _SubscriptionEndpointDecoder extends Converter<String, ServerData> {
  const _SubscriptionEndpointDecoder();

  @override
  ServerData convert(String input) => const ServerEndpointDecoder().convert(
    const EndpointDecoder().convert(IniDocument.parse(input)),
  );
}
