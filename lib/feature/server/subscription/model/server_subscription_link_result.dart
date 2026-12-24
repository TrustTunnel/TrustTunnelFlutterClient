import 'package:trusttunnel/data/model/server_data.dart';

/// The result returned to the server list.
sealed class ServerSubscriptionLinkResult {
  const ServerSubscriptionLinkResult();
}

/// Static endpoint details that the user can review before saving.
final class ImportedServerConfigurationResult extends ServerSubscriptionLinkResult {
  /// The data to show in the server form.
  final ServerData data;

  /// Creates the result of importing a static link.
  const ImportedServerConfigurationResult(this.data);
}

/// A subscription server that was saved.
final class AddedSubscriptionServerResult extends ServerSubscriptionLinkResult {
  /// The saved server name.
  final String name;

  /// Creates the result of adding a subscription.
  const AddedSubscriptionServerResult(this.name);
}
