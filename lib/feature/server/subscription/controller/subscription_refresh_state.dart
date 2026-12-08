import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/feature/server/subscription/model/subscription_refresh_result.dart';

/// The automatic refresh setting and the pending server refreshes.
sealed class SubscriptionRefreshState {
  /// The saved interval.
  final SubscriptionRefreshInterval interval;

  /// The running requests by server ID and the callbacks waiting for each result.
  final Map<String, List<ValueChanged<SubscriptionRefreshResult>>> pendingRefreshes;

  const SubscriptionRefreshState._({
    required this.interval,
    required this.pendingRefreshes,
  });

  /// The controller is ready to change the interval or refresh a server.
  const factory SubscriptionRefreshState.idle({
    required SubscriptionRefreshInterval interval,
    Map<String, List<ValueChanged<SubscriptionRefreshResult>>> pendingRefreshes,
  }) = _SubscriptionRefreshIdleState;

  /// The controller is saving a new interval.
  const factory SubscriptionRefreshState.loading({
    required SubscriptionRefreshInterval interval,
    required Map<String, List<ValueChanged<SubscriptionRefreshResult>>> pendingRefreshes,
  }) = _SubscriptionRefreshLoadingState;

  /// The controller could not save a new interval.
  const factory SubscriptionRefreshState.error({
    required SubscriptionRefreshInterval interval,
    required Map<String, List<ValueChanged<SubscriptionRefreshResult>>> pendingRefreshes,
    required PresentationException error,
  }) = _SubscriptionRefreshErrorState;

  /// The error from saving the interval, if present.
  PresentationException? get error => switch (this) {
    _SubscriptionRefreshErrorState(:final error) => error,
    _ => null,
  };

  @override
  String toString() =>
      'SubscriptionRefreshState(type: $runtimeType, interval: $interval, pendingRefreshes: ${pendingRefreshes.length})';
}

final class _SubscriptionRefreshIdleState extends SubscriptionRefreshState {
  const _SubscriptionRefreshIdleState({
    required super.interval,
    super.pendingRefreshes = const {},
  }) : super._();
}

final class _SubscriptionRefreshLoadingState extends SubscriptionRefreshState {
  const _SubscriptionRefreshLoadingState({
    required super.interval,
    required super.pendingRefreshes,
  }) : super._();
}

final class _SubscriptionRefreshErrorState extends SubscriptionRefreshState {
  @override
  final PresentationException error;

  const _SubscriptionRefreshErrorState({
    required super.interval,
    required super.pendingRefreshes,
    required this.error,
  }) : super._();
}
