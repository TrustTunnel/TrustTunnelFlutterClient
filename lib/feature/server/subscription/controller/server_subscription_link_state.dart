import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_error.dart';

/// The current step and validation result of the server subscription link form.
sealed class ServerSubscriptionLinkState {
  /// The data received from the system until the user edits the link field.
  final ServerData? initialSubscriptionData;

  /// The endpoint that needs credentials, or null when the link field is visible.
  final ServerData? credentialsServerData;

  const ServerSubscriptionLinkState._({this.initialSubscriptionData, this.credentialsServerData});

  /// The form can accept input.
  const factory ServerSubscriptionLinkState.idle({
    ServerData? initialSubscriptionData,
    ServerData? credentialsServerData,
  }) = _ServerSubscriptionLinkIdleState;

  /// The controller is importing the link or adding the subscription.
  const factory ServerSubscriptionLinkState.loading({
    required ServerData? initialSubscriptionData,
    required ServerData? credentialsServerData,
  }) = _ServerSubscriptionLinkLoadingState;

  /// The form displays an error for the current step.
  const factory ServerSubscriptionLinkState.error({
    required ServerData? initialSubscriptionData,
    required ServerData? credentialsServerData,
    required ServerSubscriptionLinkError error,
  }) = _ServerSubscriptionLinkErrorState;

  /// Whether a link import or subscription request is in progress.
  bool get loading => this is _ServerSubscriptionLinkLoadingState;

  /// The current form error, if present.
  ServerSubscriptionLinkError? get error => switch (this) {
    _ServerSubscriptionLinkErrorState(:final error) => error,
    _ => null,
  };

  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    initialSubscriptionData,
    credentialsServerData,
    error,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServerSubscriptionLinkState &&
          runtimeType == other.runtimeType &&
          initialSubscriptionData == other.initialSubscriptionData &&
          credentialsServerData == other.credentialsServerData &&
          error == other.error;

  @override
  String toString() =>
      'ServerSubscriptionLinkState(type: $runtimeType, loading: $loading, enteringCredentials: ${credentialsServerData != null})';
}

final class _ServerSubscriptionLinkIdleState extends ServerSubscriptionLinkState {
  const _ServerSubscriptionLinkIdleState({
    super.initialSubscriptionData,
    super.credentialsServerData,
  }) : super._();
}

final class _ServerSubscriptionLinkLoadingState extends ServerSubscriptionLinkState {
  const _ServerSubscriptionLinkLoadingState({
    required super.initialSubscriptionData,
    required super.credentialsServerData,
  }) : super._();
}

final class _ServerSubscriptionLinkErrorState extends ServerSubscriptionLinkState {
  @override
  final ServerSubscriptionLinkError error;

  const _ServerSubscriptionLinkErrorState({
    required super.initialSubscriptionData,
    required super.credentialsServerData,
    required this.error,
  }) : super._();
}
