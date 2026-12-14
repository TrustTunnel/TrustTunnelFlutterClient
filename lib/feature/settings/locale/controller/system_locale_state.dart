import 'dart:ui';

import 'package:flutter/foundation.dart';

/// State of the locale reported by the device.
@immutable
sealed class SystemLocaleState {
  /// Locale reported by the device.
  final Locale deviceLocale;

  /// Native name of [deviceLocale], or `null` when it is unknown.
  final String? nativeName;

  const SystemLocaleState({
    required this.deviceLocale,
    required this.nativeName,
  });

  /// Idle system locale state.
  const factory SystemLocaleState.idle({
    required Locale deviceLocale,
    required String? nativeName,
  }) = _SystemLocaleIdleState;

  /// Loading system locale state.
  const factory SystemLocaleState.loading({
    required Locale deviceLocale,
    required String? nativeName,
  }) = _SystemLocaleLoadingState;

  /// Whether the controller is currently loading the locale name.
  bool get loading => this is _SystemLocaleLoadingState;

  @override
  int get hashCode => Object.hashAll([deviceLocale, nativeName, loading]);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemLocaleState &&
          runtimeType == other.runtimeType &&
          deviceLocale == other.deviceLocale &&
          nativeName == other.nativeName &&
          loading == other.loading;

  @override
  String toString() =>
      'SystemLocaleState(type: $runtimeType, deviceLocale: $deviceLocale, nativeName: $nativeName, loading: $loading)';
}

/// Idle system locale state.
final class _SystemLocaleIdleState extends SystemLocaleState {
  const _SystemLocaleIdleState({
    required super.deviceLocale,
    required super.nativeName,
  });
}

/// Loading system locale state.
final class _SystemLocaleLoadingState extends SystemLocaleState {
  const _SystemLocaleLoadingState({
    required super.deviceLocale,
    required super.nativeName,
  });
}
