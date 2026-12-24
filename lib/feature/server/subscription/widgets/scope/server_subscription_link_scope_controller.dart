import 'package:trusttunnel/common/error/model/domain_exception.dart';

/// The fields and commands available to the link form.
abstract interface class ServerSubscriptionLinkScopeController {
  /// Whether the controller is importing the link or adding the subscription.
  abstract final bool loading;

  /// Validates [link] and imports its configuration or adds the subscription server.
  void submitLink({void Function(DomainException)? onError, required String link});
}
