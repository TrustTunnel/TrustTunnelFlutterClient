import 'package:flutter/foundation.dart';

/// Provides the confirmed Kill Switch setting and notifies listeners during writes.
abstract interface class KillSwitchScopeController implements Listenable {
  /// Whether Kill Switch is enabled. Always true on unsupported platforms.
  bool get enabled;

  /// Whether the setting is being saved.
  bool get loading;

  /// Saves [enabled] on supported platforms and calls [onError] if saving fails.
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  });
}
