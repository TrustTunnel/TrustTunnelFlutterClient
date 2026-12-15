import 'package:trusttunnel/common/error/model/presentation_exception.dart';

/// The current Kill Switch setting and the status of writes to storage.
sealed class KillSwitchState {
  /// Whether Kill Switch is enabled according to the initial setting or last successful write.
  final bool enabled;

  const KillSwitchState._({required this.enabled});

  /// The setting is ready for use.
  const factory KillSwitchState.idle({required bool enabled}) = _KillSwitchIdleState;

  /// A write is in progress.
  const factory KillSwitchState.loading({required bool enabled}) = _KillSwitchLoadingState;

  /// A write failed. [enabled] retains the previous value.
  const factory KillSwitchState.error({
    required bool enabled,
    required PresentationException error,
  }) = _KillSwitchErrorState;

  /// Whether a write is in progress.
  bool get loading => this is _KillSwitchLoadingState;

  /// The error from the failed write, when present.
  PresentationException? get error => switch (this) {
    _KillSwitchErrorState(:final error) => error,
    _ => null,
  };

  @override
  int get hashCode => Object.hash(runtimeType, enabled, error);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KillSwitchState && runtimeType == other.runtimeType && enabled == other.enabled && error == other.error;

  @override
  String toString() => 'KillSwitchState(type: $runtimeType, enabled: $enabled)';
}

final class _KillSwitchIdleState extends KillSwitchState {
  const _KillSwitchIdleState({required super.enabled}) : super._();
}

final class _KillSwitchLoadingState extends KillSwitchState {
  const _KillSwitchLoadingState({required super.enabled}) : super._();
}

final class _KillSwitchErrorState extends KillSwitchState {
  @override
  final PresentationException error;

  const _KillSwitchErrorState({required super.enabled, required this.error}) : super._();
}
