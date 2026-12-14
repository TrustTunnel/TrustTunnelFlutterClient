import 'package:trusttunnel/common/error/model/presentation_exception.dart';

/// The last confirmed Kill Switch setting and the current storage operation.
sealed class KillSwitchState {
  /// The saved value, or null until a read or write succeeds.
  final bool? enabled;

  const KillSwitchState._({required this.enabled});

  /// The confirmed setting is ready for use.
  const factory KillSwitchState.idle({required bool enabled}) = _KillSwitchIdleState;

  /// A storage operation is in progress.
  const factory KillSwitchState.loading({required bool? enabled}) = _KillSwitchLoadingState;

  /// A storage operation failed. [enabled] retains the last confirmed value.
  const factory KillSwitchState.error({
    required bool? enabled,
    required PresentationException error,
  }) = _KillSwitchErrorState;

  /// Whether a read or write is in progress.
  bool get loading => this is _KillSwitchLoadingState;

  /// The error from the failed operation, when present.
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
  const _KillSwitchIdleState({required bool enabled}) : super._(enabled: enabled);
}

final class _KillSwitchLoadingState extends KillSwitchState {
  const _KillSwitchLoadingState({required super.enabled}) : super._();
}

final class _KillSwitchErrorState extends KillSwitchState {
  @override
  final PresentationException error;

  const _KillSwitchErrorState({required super.enabled, required this.error}) : super._();
}
