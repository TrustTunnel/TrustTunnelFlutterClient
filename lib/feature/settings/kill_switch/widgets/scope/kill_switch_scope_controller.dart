import 'package:flutter/foundation.dart';

/// Provides the Kill Switch setting and notifies listeners when writes change state.
abstract interface class KillSwitchScopeController implements Listenable {
  /// Whether Kill Switch is enabled according to the initial setting or last successful write.
  bool get enabled;

  /// Whether the setting is being saved.
  bool get loading;

  /// Saves [enabled] and calls [onError] if saving fails.
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  });
}
