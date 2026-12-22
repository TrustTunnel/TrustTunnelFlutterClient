/// Provides language names reported by the platform.
abstract class LocaleNameDataSource {
  /// Returns native names for [languageCodes], keyed by language code.
  ///
  /// Codes without a platform name are omitted.
  Future<Map<String, String>> getLanguageNames(Iterable<String> languageCodes);
}
