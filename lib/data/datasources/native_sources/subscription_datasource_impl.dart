import 'package:flutter/services.dart';
import 'package:trusttunnel/data/datasources/subscription_datasource.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:vpn_plugin/platform_api.g.dart';

/// Fetches subscriptions through the native SDK.
final class SubscriptionDataSourceImpl implements SubscriptionDataSource {
  final ISubscription _platformApi;

  const SubscriptionDataSourceImpl({required this._platformApi});

  @override
  Future<String> refresh(String endpointToml) async {
    try {
      return await _platformApi.fetchAndApply(endpointToml: endpointToml);
    } on PlatformException catch (error, stackTrace) {
      final code = SubscriptionErrorCode.values.firstWhere(
        (code) => code.sdkCode == error.code,
        orElse: () => SubscriptionErrorCode.unknown,
      );
      Error.throwWithStackTrace(SubscriptionRefreshException(code: code), stackTrace);
    }
  }
}
