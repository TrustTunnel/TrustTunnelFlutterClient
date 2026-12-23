import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

/// Provides localized names for [LocaleType] options.
extension LocaleTypeDisplayNameExtension on LocaleType {
  /// Returns the localized name of this locale option.
  ///
  /// [LocaleType.system] wraps [systemLocaleName] into a localized "System (…)"
  /// label; other options use their fixed [nativeName].
  String toDisplayName(BuildContext context, {required String systemLocaleName}) => switch (this) {
    LocaleType.system => context.ln.systemLanguage(systemLocaleName),
    _ => nativeName!,
  };
}
