import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_state.dart';

/// The fields and commands available to the link form.
abstract interface class ServerSubscriptionLinkScopeController {
  /// Whether the form shows the credential fields.
  bool get enteringCredentials;

  /// Whether the controller is processing a link or credentials.
  bool get loading;

  /// The error for the current step, or null if there is no error.
  ServerSubscriptionLinkError? get error;

  /// Processes [input] or retries the system link that opened the form.
  void submitLink(String input);

  /// Adds the subscription with the supplied credentials.
  ///
  /// Two empty fields send the URL without extra credentials.
  void submitCredentials({required String username, required String password});

  /// Clears link feedback and discards the original system link data.
  void linkChanged();

  /// Clears credential feedback.
  void credentialsChanged();

  /// Returns to the link field.
  void returnToLink();
}
