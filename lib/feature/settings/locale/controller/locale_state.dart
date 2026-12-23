import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

/// State of the locale selected by the user.
@immutable
sealed class LocaleState {
  /// Locale options available for selection, with [LocaleType.system] first.
  final List<LocaleType> locales;

  /// The selected locale option.
  final LocaleType pickedLocaleType;

  const LocaleState({
    required this.locales,
    required this.pickedLocaleType,
  });

  /// Idle locale state.
  const factory LocaleState.idle({
    required List<LocaleType> locales,
    required LocaleType pickedLocaleType,
  }) = _LocaleIdleState;

  /// Loading locale state.
  const factory LocaleState.loading({
    required List<LocaleType> locales,
    required LocaleType pickedLocaleType,
  }) = _LocaleLoadingState;

  /// Whether the controller is currently processing a locale change.
  bool get loading => this is _LocaleLoadingState;

  @override
  int get hashCode => Object.hashAll([
    Object.hashAll(locales),
    pickedLocaleType,
    loading,
  ]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocaleState &&
          runtimeType == other.runtimeType &&
          listEquals(locales, other.locales) &&
          pickedLocaleType == other.pickedLocaleType &&
          loading == other.loading;

  @override
  String toString() => 'LocaleState(type: $runtimeType, pickedLocaleType: $pickedLocaleType, loading: $loading)';
}

/// Idle locale state.
final class _LocaleIdleState extends LocaleState {
  const _LocaleIdleState({
    required super.locales,
    required super.pickedLocaleType,
  });
}

/// Loading locale state.
final class _LocaleLoadingState extends LocaleState {
  const _LocaleLoadingState({
    required super.locales,
    required super.pickedLocaleType,
  });
}
