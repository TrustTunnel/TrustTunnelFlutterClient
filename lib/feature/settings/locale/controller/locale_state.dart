import 'package:flutter/foundation.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

/// Immutable snapshot of the locale selection.
@immutable
final class LocaleState {
  /// Locale options available for selection, with [LocaleType.system] first.
  final List<LocaleType> locales;

  /// The selected locale option.
  final LocaleType pickedLocaleType;

  const LocaleState({
    required this.locales,
    required this.pickedLocaleType,
  });

  @override
  int get hashCode => Object.hash(
    Object.hashAll(locales),
    pickedLocaleType,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocaleState && listEquals(locales, other.locales) && pickedLocaleType == other.pickedLocaleType;
}
