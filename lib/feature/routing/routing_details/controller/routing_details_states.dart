import 'package:trusttunnel/common/error/model/presentation_exception.dart';
import 'package:trusttunnel/data/model/routing_profile_data.dart';

/// {@template Routings_state}
/// State representation for Routings-related operations.
/// {@endtemplate}
sealed class RoutingDetailsState {
  /// The current profile data, if available.
  final RoutingProfileData? data;

  /// The profile data at load time, if available.
  final RoutingProfileData? initialData;
  final bool hasInvalidRules;

  const RoutingDetailsState._({
    required this.data,
    required this.initialData,
    required this.hasInvalidRules,
  });

  const factory RoutingDetailsState.initial() = _InitialRoutingDetailsState;

  /// Initial / idle state
  const factory RoutingDetailsState.idle({
    required RoutingProfileData? data,
    required RoutingProfileData? initialData,
    required bool hasInvalidRules,
  }) = _IdleRoutingDetailsState;

  /// Loading state
  ///
  /// Set [updatingPartOfProfile] when clearing rules or changing the default mode.
  const factory RoutingDetailsState.loading({
    required RoutingProfileData? data,
    required RoutingProfileData? initialData,
    required bool hasInvalidRules,
    required bool updatingPartOfProfile,
  }) = _LoadingRoutingDetailState;

  /// Error state
  const factory RoutingDetailsState.exception({
    required RoutingProfileData? data,
    required RoutingProfileData? initialData,
    required bool hasInvalidRules,
    required PresentationException exception,
  }) = _ErrorRoutingDetailState;

  PresentationException? get error =>
      this is _ErrorRoutingDetailState ? (this as _ErrorRoutingDetailState).error : null;

  bool get loading => this is _LoadingRoutingDetailState;

  /// Whether the controller is clearing rules or changing the default mode.
  bool get updatingPartOfProfile => false;

  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    data,
    initialData,
    error,
    loading,
    updatingPartOfProfile,
    hasInvalidRules,
  ]);

  @override
  String toString() =>
      'RoutingDetailsState(type: $runtimeType, '
      'data: $data, initialData: $initialData, hasInvalidRules: $hasInvalidRules, '
      'loading: $loading, updatingPartOfProfile: $updatingPartOfProfile)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RoutingDetailsState &&
          runtimeType == other.runtimeType &&
          data == other.data &&
          initialData == other.initialData &&
          error == other.error &&
          hasInvalidRules == other.hasInvalidRules &&
          loading == other.loading &&
          updatingPartOfProfile == other.updatingPartOfProfile;
}

final class _IdleRoutingDetailsState extends RoutingDetailsState {
  const _IdleRoutingDetailsState({
    required super.data,
    required super.initialData,
    required super.hasInvalidRules,
  }) : super._();
}

final class _InitialRoutingDetailsState extends _IdleRoutingDetailsState {
  const _InitialRoutingDetailsState()
    : super(
        data: null,
        initialData: null,
        hasInvalidRules: false,
      );
}

final class _LoadingRoutingDetailState extends RoutingDetailsState {
  @override
  final bool updatingPartOfProfile;

  const _LoadingRoutingDetailState({
    required super.data,
    required super.initialData,
    required super.hasInvalidRules,
    required this.updatingPartOfProfile,
  }) : super._();
}

final class _ErrorRoutingDetailState extends RoutingDetailsState {
  final PresentationException exception;

  const _ErrorRoutingDetailState({
    required this.exception,
    required super.data,
    required super.initialData,
    required super.hasInvalidRules,
  }) : super._();
}
