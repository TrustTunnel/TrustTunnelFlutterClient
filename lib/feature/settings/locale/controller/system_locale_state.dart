import 'dart:ui';

import 'package:flutter/foundation.dart';

/// Immutable snapshot of the locale reported by the device.
@immutable
final class SystemLocaleState {
  /// Locale reported by the device.
  final Locale deviceLocale;

  /// Native name of [deviceLocale], or `null` when it is unknown.
  final String? nativeName;

  const SystemLocaleState({
    required this.deviceLocale,
    required this.nativeName,
  });

  @override
  int get hashCode => Object.hash(deviceLocale, nativeName);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SystemLocaleState && deviceLocale == other.deviceLocale && nativeName == other.nativeName;
}
