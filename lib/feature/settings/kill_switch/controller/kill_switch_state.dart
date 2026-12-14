import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';

/// The confirmed Kill Switch setting and the current save operation.
@immutable
final class KillSwitchState {
  /// Whether Kill Switch was enabled at the last successful write or initial read.
  final bool enabled;

  /// Whether a write is in progress.
  final bool loading;

  /// The save error, when a write has failed.
  final PresentationException? error;

  /// The setting is ready for changes.
  const KillSwitchState.idle({
    required this.enabled,
  }) : loading = false,
       error = null;

  /// A write is in progress and [enabled] still reflects the confirmed value.
  const KillSwitchState.loading({
    required this.enabled,
  }) : loading = true,
       error = null;

  /// A write failed and [enabled] still reflects the confirmed value.
  const KillSwitchState.error({
    required this.enabled,
    required PresentationException this.error,
  }) : loading = false;
}
