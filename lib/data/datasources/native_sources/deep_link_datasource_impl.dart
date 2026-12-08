import 'package:trusttunnel/data/datasources/deep_link_datasource.dart';
import 'package:vpn_plugin/domain/configuration_codec.dart';
import 'package:vpn_plugin/models/endpoint.dart';
import 'package:vpn_plugin/platform_api.g.dart' show IDeepLink;

/// Uses the native link codec and preserves the full decoded TOML.
final class DeepLinkDataSourceImpl implements DeepLinkDataSource {
  final IDeepLink _platformApi;
  final ConfigurationSectionConverter<Endpoint, String> _endpointEncoder;

  const DeepLinkDataSourceImpl({
    required this._platformApi,
    required this._endpointEncoder,
  });

  @override
  Future<String> createLink({required Endpoint endpoint}) => _platformApi.encode(
    endpointToml: _endpointEncoder.convert(endpoint),
  );

  @override
  Future<String> readLinkToml(String link) => _platformApi.decode(uri: link);
}
