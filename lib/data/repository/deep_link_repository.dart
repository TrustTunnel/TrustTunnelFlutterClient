import 'package:trusttunnel/common/utils/server_endpoint_encoder.dart';
import 'package:trusttunnel/common/utils/subscription_endpoint_codec.dart';
import 'package:trusttunnel/data/datasources/deep_link_datasource.dart';
import 'package:trusttunnel/data/model/server_data.dart';

abstract class DeepLinkRepository {
  /// Creates a server link with TLS certificate verification enabled and Anti-DPI disabled.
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
    endpoint: const ServerEndpointEncoder().convert(server.withServerLinkDefaults()),
  );

  @override
  Future<ServerData> parseDataFromLink({required String deepLink}) async {
    try {
      final String toml = await _deepLinkDataSource.readLinkToml(deepLink);

      return const SubscriptionEndpointCodec().decodeLink(toml);
    } on Exception catch (_, stackTrace) {
      // Native decoder errors can contain the link or the decoded configuration.
      Error.throwWithStackTrace(const FormatException('Could not decode server link'), stackTrace);
    }
  }
}
