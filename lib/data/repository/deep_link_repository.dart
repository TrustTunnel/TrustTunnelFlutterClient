import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_endpoint_decoder.dart';
import 'package:trusttunnel/common/utils/server_endpoint_encoder.dart';
import 'package:trusttunnel/data/datasources/deep_link_datasource.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:vpn_plugin/domain/configuration_codec.dart';
import 'package:vpn_plugin/models/endpoint.dart';
import 'package:vpn_plugin/models/ini_document.dart';
import 'package:vpn_plugin/models/tls_profile.dart';
import 'package:vpn_plugin/models/upstream_protocol.dart';

abstract class DeepLinkRepository {
  Future<String> createLink({required ServerData server});

  /// Decodes a TrustTunnel link, retaining a subscription URL if the plugin returns it.
  ///
  /// A link with only a subscription URL returns [ServerData.empty] with that URL.
  Future<ServerData> parseDataFromLink({
    required String deepLink,
  });
}

class DeepLinkRepositoryImpl implements DeepLinkRepository {
  final DeepLinkDataSource _deepLinkDataSource;

  const DeepLinkRepositoryImpl({required this._deepLinkDataSource});

  @override
  Future<String> createLink({required ServerData server}) => _deepLinkDataSource.createLink(
    endpoint: const ServerEndpointEncoder().convert(server),
  );

  @override
  Future<ServerData> parseDataFromLink({required String deepLink}) async {
    try {
      final toml = await _deepLinkDataSource.readLinkToml(deepLink);
      final document = IniDocument.parse(toml);
      final endpointSection = document.section(ConfigurationCodecKeys.endpointSection);
      final url =
          endpointSection.getString('subscription_url') ?? document.section('endpoint.subscription').getString('url');
      final subscription = SubscriptionUrl.tryParse(url);
      if (url != null && subscription == null) {
        throw const FormatException('Invalid subscription URL');
      }

      final endpoint = const EndpointDecoder().convert(document);
      const decoder = ServerEndpointDecoder();
      if (subscription == null) {
        if (endpoint.addresses.isEmpty) {
          throw const FormatException('Missing server address');
        }

        // Keep TLS certificate verification enabled for ordinary server links.
        // TODO: Check if this is correct (Ignore anti-DPI to preserve the previous behavior for these links).
        return decoder.convert(endpoint).copyWith(skipVerification: false, antiDpi: false);
      }

      final name = endpointSection.getString(ConfigurationCodecKeys.name)?.trim() ?? '';
      if (name.isEmpty && !_hasStaticEndpointSettings(endpoint, endpointSection)) {
        return ServerData.empty(subscriptionUrl: subscription);
      }

      return decoder
          .convert(endpoint)
          .copyWith(
            name: name,
            subscriptionUrl: ValueData(subscription),
          );
    } on Exception catch (_, stackTrace) {
      // Native decoder errors can contain the link or the decoded configuration.
      Error.throwWithStackTrace(const FormatException('Could not decode server link'), stackTrace);
    }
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
