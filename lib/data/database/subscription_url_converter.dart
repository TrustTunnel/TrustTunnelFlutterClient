import 'package:drift/drift.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';

/// Stores the request URL and keeps generated row descriptions free of its value.
final class SubscriptionUrlConverter extends TypeConverter<SubscriptionUrl, String> {
  const SubscriptionUrlConverter();

  @override
  SubscriptionUrl fromSql(String fromDb) =>
      SubscriptionUrl.tryParse(fromDb) ?? (throw const FormatException('Invalid stored subscription URL'));

  @override
  String toSql(SubscriptionUrl value) => value.requestUri.toString();
}
