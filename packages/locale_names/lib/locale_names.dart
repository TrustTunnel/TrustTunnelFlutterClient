import 'package:flutter/services.dart';

/// Provides language names reported by the operating system.
class LocaleNames {
  static const MethodChannel _channel = MethodChannel(
    'trusttunnel/locale_names',
  );

  /// Creates a client for the platform locale name channel.
  const LocaleNames();

  /// Returns native names for [languageTags], keyed by tag.
  ///
  /// Tags for which the platform has no name are omitted. Throws a
  /// [MissingPluginException] when the current platform has no implementation.
  Future<Map<String, String>> getLanguageNames(
    Iterable<String> languageTags,
  ) async {
    final tags = languageTags.toSet().toList(growable: false);
    if (tags.isEmpty) {
      return const {};
    }

    final rawNames = await _channel.invokeMethod<Map<Object?, Object?>>(
      'getLanguageNames',
      <String, Object>{'tags': tags},
    );
    final names = <String, String>{};

    rawNames?.forEach((key, value) {
      if (key is String && value is String) {
        names[key] = value;
      }
    });

    return names;
  }
}
