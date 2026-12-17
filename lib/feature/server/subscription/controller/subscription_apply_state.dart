import 'package:trusttunnel/feature/vpn/models/vpn_endpoint_attempt.dart';

/// A temporary VPN endpoint may need one recovery before settings can synchronize.
sealed class SubscriptionApplyState {
  const SubscriptionApplyState._();

  /// No temporary endpoint is in use.
  const factory SubscriptionApplyState.idle() = _SubscriptionApplyIdleState;

  /// Tracks a connection while the VPN or storage operation is in progress.
  const factory SubscriptionApplyState.loading({
    required VpnEndpointAttempt attempt,
    required SubscriptionApplyStage stage,
  }) = _SubscriptionApplyLoadingState;

  /// The VPN invalidates this attempt on a newer command.
  VpnEndpointAttempt? get attempt => null;

  /// Current step of the active replacement, or null when idle.
  SubscriptionApplyStage? get stage => null;
}

final class _SubscriptionApplyIdleState extends SubscriptionApplyState {
  const _SubscriptionApplyIdleState() : super._();
}

final class _SubscriptionApplyLoadingState extends SubscriptionApplyState {
  @override
  final VpnEndpointAttempt attempt;

  @override
  final SubscriptionApplyStage stage;

  const _SubscriptionApplyLoadingState({required this.attempt, required this.stage}) : super._();
}

/// Only an initial connection failure can trigger recovery.
enum SubscriptionApplyStage {
  /// Waiting for the new endpoint to connect.
  connecting,

  /// Waiting for the previous working endpoint to reconnect.
  restoringPreviousEndpoint,

  /// Recording the result or retrying a failed write or server reload.
  savingConnectionResult,
}
