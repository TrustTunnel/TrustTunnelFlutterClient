import 'package:flutter/foundation.dart';

/// Provides the confirmed Kill Switch setting and notifies listeners during writes.
abstract interface class KillSwitchScopeController implements Listenable {
  /// Whether Kill Switch is enabled in the last confirmed setting.
  bool get enabled;

  /// Whether the setting is being saved.
  bool get loading;

  /// Saves [enabled] and calls [onError] if saving fails.
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  });
}
