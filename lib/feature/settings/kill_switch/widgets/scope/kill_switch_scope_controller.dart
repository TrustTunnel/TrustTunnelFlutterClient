import 'package:flutter/foundation.dart';

/// Provides the Kill Switch setting and notifies listeners when storage operations change state.
abstract interface class KillSwitchScopeController implements Listenable {
  /// The last confirmed value, or null until a read or write succeeds.
  bool? get enabled;

  /// Whether the setting is being read or saved.
  bool get loading;

  /// Saves [enabled] and calls [onError] if saving fails.
  void setEnabled(
    bool enabled, {
    VoidCallback? onError,
  });
}
