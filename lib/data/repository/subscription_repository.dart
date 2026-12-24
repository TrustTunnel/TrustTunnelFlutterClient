import 'package:trusttunnel/common/utils/subscription_endpoint_codec.dart';
import 'package:trusttunnel/data/datasources/subscription_datasource.dart';
import 'package:trusttunnel/data/datasources/subscription_refresh_settings_datasource.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';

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
    const codec = SubscriptionEndpointCodec();
    try {
      final String request = codec.encodeRequest(data);
      final String response = await _dataSource.refresh(request);

      return codec.decodeResponse(response, data);
    } on SubscriptionException {
      rethrow;
    } on FormatException catch (_, stackTrace) {
      Error.throwWithStackTrace(
        const SubscriptionRefreshException(code: SubscriptionErrorCode.invalidConfig),
        stackTrace,
      );
    } on Object catch (_, stackTrace) {
      // Adapter errors and TOML can contain credentials.
      Error.throwWithStackTrace(const SubscriptionRefreshException(), stackTrace);
    }
  }
}
