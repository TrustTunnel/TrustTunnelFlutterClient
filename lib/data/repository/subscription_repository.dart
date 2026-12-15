import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_endpoint_decoder.dart';
import 'package:trusttunnel/common/utils/server_endpoint_encoder.dart';
import 'package:trusttunnel/data/datasources/subscription_datasource.dart';
import 'package:trusttunnel/data/datasources/subscription_refresh_settings_datasource.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:vpn_plugin/domain/configuration_codec.dart';
import 'package:vpn_plugin/models/ini_document.dart';

/// Retrieves subscription endpoints and stores the automatic refresh setting.
abstract interface class SubscriptionRepository {
  /// Returns the saved interval or the default interval of 24 hours.
  Future<SubscriptionRefreshInterval> getRefreshInterval();

  /// Saves [interval] for automatic refreshes.
  ///
  /// Throws [SubscriptionRefreshIntervalSaveException] if the write fails.
  Future<void> setRefreshInterval(SubscriptionRefreshInterval interval);

  /// Returns the refreshed server data and UTC refresh time.
  ///
  /// Throws [MissingSubscriptionUrlException] if [data] has no subscription URL
  /// or [SubscriptionRefreshException] if a usable endpoint could not be retrieved.
  Future<ServerData> refresh(ServerData data);
}

/// Prepares SDK requests and maps subscription responses to server data.
final class SubscriptionRepositoryImpl implements SubscriptionRepository {
  final SubscriptionDataSource _dataSource;
  final SubscriptionRefreshSettingsDataSource _refreshSettingsDataSource;

  const SubscriptionRepositoryImpl({
    required this._dataSource,
    required this._refreshSettingsDataSource,
  });

  @override
  Future<SubscriptionRefreshInterval> getRefreshInterval() => _refreshSettingsDataSource.getRefreshInterval();

  @override
  Future<void> setRefreshInterval(SubscriptionRefreshInterval interval) =>
      _refreshSettingsDataSource.setRefreshInterval(interval);

  @override
  Future<ServerData> refresh(ServerData data) async {
    final url = data.subscriptionUrl;
    if (url == null) {
      throw const MissingSubscriptionUrlException();
    }

    try {
      final document = IniDocument();
      final section = document.section('endpoint.subscription')..setString('url', url.requestUri.toString());
      final lastFetchedAt = data.subscriptionLastFetchedAt;
      if (lastFetchedAt != null) {
        section.setString('last_fetched_at', lastFetchedAt.toUtc().toIso8601String());
      }

      final endpointData = data.copyWith(
        subscriptionUrl: const ValueData(null),
        subscriptionLastFetchedAt: const ValueData(null),
      );
      final String endpointToml;
      if (endpointData == const ServerData.empty()) {
        endpointToml = (IniDocument()..section('endpoint')).toString();
      } else {
        endpointToml = const EndpointEncoder().convert(const ServerEndpointEncoder().convert(data));
      }

      final response = await _dataSource.refresh('$endpointToml$document');
      if (response == null) {
        throw const SubscriptionRefreshException();
      }

      final updated = IniDocument.parse(response);
      final endpoint = const EndpointDecoder().convert(updated);
      if (endpoint.addresses.isEmpty || endpoint.hostName.isEmpty) {
        throw const SubscriptionRefreshException();
      }

      final fetchedAt = updated.section('endpoint.subscription').getString('last_fetched_at');
      final name = updated.section('endpoint').getString('name')?.trim();

      return const ServerEndpointDecoder()
          .convert(endpoint)
          .copyWith(
            name: name == null || name.isEmpty ? endpoint.hostName : name,
            subscriptionUrl: ValueData(url),
            subscriptionLastFetchedAt: ValueData(
              (DateTime.tryParse(fetchedAt ?? '') ?? DateTime.now()).toUtc(),
            ),
          );
    } on SubscriptionRefreshException {
      rethrow;
    } on Exception catch (_, stackTrace) {
      // Adapter errors and TOML can contain credentials.
      Error.throwWithStackTrace(const SubscriptionRefreshException(), stackTrace);
    }
  }
}
