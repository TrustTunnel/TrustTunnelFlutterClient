import 'package:collection/collection.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_request.dart';

/// The automatic refresh setting and the pending server refreshes.
sealed class SubscriptionRefreshState {
  static const _pendingRefreshesEquality = MapEquality<String, SubscriptionRefreshRequest>();

  /// Null until preferences have been read successfully.
  final SubscriptionRefreshInterval? interval;

  /// The running requests by server ID and the callbacks waiting for each result.
  final Map<String, SubscriptionRefreshRequest> pendingRefreshes;

  /// A temporary pause after a local storage failure.
  final DateTime? deferAutomaticUntil;

  const SubscriptionRefreshState._({
    required this.interval,
    required this.pendingRefreshes,
    this.deferAutomaticUntil,
  });

  /// The controller has yet to load the interval.
  const factory SubscriptionRefreshState.initial() = _SubscriptionRefreshInitialState;

  /// The controller is ready to change the interval or refresh a server.
  const factory SubscriptionRefreshState.idle({
    required SubscriptionRefreshInterval? interval,
    Map<String, SubscriptionRefreshRequest> pendingRefreshes,
    DateTime? deferAutomaticUntil,
  }) = _SubscriptionRefreshIdleState;

  /// The controller is saving a new interval.
  const factory SubscriptionRefreshState.loading({
    required SubscriptionRefreshInterval? interval,
    required Map<String, SubscriptionRefreshRequest> pendingRefreshes,
    DateTime? deferAutomaticUntil,
  }) = _SubscriptionRefreshLoadingState;

  /// The controller could not save a new interval.
  const factory SubscriptionRefreshState.error({
    required SubscriptionRefreshInterval? interval,
    required Map<String, SubscriptionRefreshRequest> pendingRefreshes,
    DateTime? deferAutomaticUntil,
    required SubscriptionRefreshIntervalSaveException error,
  }) = _SubscriptionRefreshErrorState;

  /// The error from saving the interval, if present.
  SubscriptionRefreshIntervalSaveException? get error => switch (this) {
    _SubscriptionRefreshErrorState(:final error) => error,
    _ => null,
  };

  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    interval,
    error,
    _pendingRefreshesEquality.hash(pendingRefreshes),
    deferAutomaticUntil,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionRefreshState &&
          runtimeType == other.runtimeType &&
          interval == other.interval &&
          error == other.error &&
          deferAutomaticUntil == other.deferAutomaticUntil &&
          _pendingRefreshesEquality.equals(pendingRefreshes, other.pendingRefreshes);

  @override
  String toString() =>
      'SubscriptionRefreshState(type: $runtimeType, interval: $interval, pendingRefreshes: ${pendingRefreshes.length})';
}

final class _SubscriptionRefreshInitialState extends SubscriptionRefreshState {
  const _SubscriptionRefreshInitialState()
    : super._(
        interval: null,
        pendingRefreshes: const {},
      );
}

final class _SubscriptionRefreshIdleState extends SubscriptionRefreshState {
  const _SubscriptionRefreshIdleState({
    required super.interval,
    super.pendingRefreshes = const {},
    super.deferAutomaticUntil,
  }) : super._();
}

final class _SubscriptionRefreshLoadingState extends SubscriptionRefreshState {
  const _SubscriptionRefreshLoadingState({
    required super.interval,
    required super.pendingRefreshes,
    super.deferAutomaticUntil,
  }) : super._();
}

final class _SubscriptionRefreshErrorState extends SubscriptionRefreshState {
  @override
  final SubscriptionRefreshIntervalSaveException error;

  const _SubscriptionRefreshErrorState({
    required super.interval,
    required super.pendingRefreshes,
    super.deferAutomaticUntil,
    required this.error,
  }) : super._();
}
