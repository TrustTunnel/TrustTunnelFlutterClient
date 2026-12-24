/// The result of the latest manual refresh in the server details form.
sealed class SubscriptionDetailsState {
  const SubscriptionDetailsState();

  /// The form can request a refresh.
  const factory SubscriptionDetailsState.idle() = _SubscriptionDetailsIdleState;

  /// The form is waiting for a refresh result.
  const factory SubscriptionDetailsState.loading() = _SubscriptionDetailsLoadingState;

  /// The last manual refresh request failed.
  const factory SubscriptionDetailsState.error() = _SubscriptionDetailsErrorState;

  /// Whether the form is waiting for a refresh result.
  bool get loading => this is _SubscriptionDetailsLoadingState;

  /// Whether the last manual refresh failed.
  bool get refreshFailed => this is _SubscriptionDetailsErrorState;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  bool operator ==(Object other) => other is SubscriptionDetailsState && runtimeType == other.runtimeType;

  @override
  String toString() => 'SubscriptionDetailsState(type: $runtimeType, loading: $loading)';
}

final class _SubscriptionDetailsIdleState extends SubscriptionDetailsState {
  const _SubscriptionDetailsIdleState();
}

final class _SubscriptionDetailsLoadingState extends SubscriptionDetailsState {
  const _SubscriptionDetailsLoadingState();
}

final class _SubscriptionDetailsErrorState extends SubscriptionDetailsState {
  const _SubscriptionDetailsErrorState();
}
