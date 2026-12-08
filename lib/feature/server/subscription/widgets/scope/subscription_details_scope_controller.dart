import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';

/// The refresh feedback and commands available to the subscription section.
abstract interface class SubscriptionDetailsScopeController {
  /// Whether the section is waiting for a refresh result.
  bool get loading;

  /// Whether the last manual refresh failed and the section still shows the error.
  bool get refreshFailed;

  /// Refreshes [serverId] and calls [onUpdated] if its endpoint changes.
  void refresh(String serverId, {required VoidCallback onUpdated});

  /// Copies [url] without its credentials and reports the result through a callback.
  void copyUrl(
    SubscriptionUrl url, {
    required VoidCallback onCopied,
    required VoidCallback onError,
  });
}
