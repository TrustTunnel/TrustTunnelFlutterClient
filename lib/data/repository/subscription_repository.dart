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

/// Prepares subscription requests and maps successful responses to server data.
final class SubscriptionRepository {
  final SubscriptionDataSource _dataSource;
  final SubscriptionRefreshSettingsDataSource _refreshSettingsDataSource;

  const SubscriptionRepository({
    required this._dataSource,
    required this._refreshSettingsDataSource,
  });

  /// Returns the saved interval or the default interval of 24 hours.
  SubscriptionRefreshInterval get refreshInterval => _refreshSettingsDataSource.refreshInterval;

  /// Saves the interval for automatic refreshes.
  ///
  /// Throws [SubscriptionException] if storage rejects the write.
  Future<void> setRefreshInterval(SubscriptionRefreshInterval interval) async {
    final saved = await _refreshSettingsDataSource.setRefreshInterval(interval);
    if (!saved) {
      throw const SubscriptionException();
    }
  }

  /// Returns the server data and UTC refresh time from the SDK response.
  ///
  /// Throws [SubscriptionException] when the operation fails or has no result.
  Future<ServerData> refresh(ServerData data) async {
    final url = data.subscriptionUrl;
    if (url == null) {
      throw const SubscriptionException();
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
        throw const SubscriptionException();
      }

      final updated = IniDocument.parse(response);
      final endpoint = const EndpointDecoder().convert(updated);
      if (endpoint.addresses.isEmpty || endpoint.hostName.isEmpty) {
        throw const SubscriptionException();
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
    } on Exception catch (_, stackTrace) {
      // Adapter errors and TOML can contain credentials.
      Error.throwWithStackTrace(const SubscriptionException(), stackTrace);
    }
  }
}
