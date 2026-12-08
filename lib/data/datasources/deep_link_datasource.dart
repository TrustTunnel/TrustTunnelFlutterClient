import 'package:vpn_plugin/models/endpoint.dart';

/// Encodes and decodes TrustTunnel configuration links.
abstract interface class DeepLinkDataSource {
  /// Encodes [endpoint] as a TrustTunnel link.
  Future<String> createLink({required Endpoint endpoint});

  /// Returns the complete endpoint TOML for [link], including subscription fields if present.
  Future<String> readLinkToml(String link);
}
