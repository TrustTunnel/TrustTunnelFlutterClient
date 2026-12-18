import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';

/// The link does not match a supported input format.
final class InvalidServerLinkException implements PresentationException {
  /// Creates a validation failure without retaining the link.
  const InvalidServerLinkException();

  @override
  String toLocalizedString(BuildContext context) => context.ln.serverLinkInvalid;
}

/// A failure while decoding a link, fetching a subscription or saving the server.
final class ServerLinkImportException implements PresentationException {
  /// The sanitized subscription failure, if the operation reported one.
  final SubscriptionException? cause;

  /// Retains only safe domain errors, never raw links or platform messages.
  const ServerLinkImportException({this.cause});

  /// Whether the subscription rejected the supplied credentials.
  bool get isInvalidCredentials => switch (cause) {
    SubscriptionRefreshException(code: SubscriptionErrorCode.invalidCredentials) => true,
    _ => false,
  };

  @override
  String toLocalizedString(BuildContext context) =>
      isInvalidCredentials ? context.ln.serverLinkInvalidCredentials : context.ln.serverLinkAddFailed;
}
