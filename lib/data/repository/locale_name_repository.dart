import 'package:trusttunnel/data/datasources/locale_name_datasource.dart';

/// Provides native language names reported by the platform.
abstract class LocaleNameRepository {
  /// Returns the native name of [languageCode], or `null` when it is unknown.
  Future<String?> getLanguageName(String languageCode);
}

class LocaleNameRepositoryImpl implements LocaleNameRepository {
  final LocaleNameDataSource _dataSource;

  LocaleNameRepositoryImpl({required this._dataSource});

  @override
  Future<String?> getLanguageName(String languageCode) async {
    final names = await _dataSource.getLanguageNames([languageCode]);

    return names[languageCode];
  }
}
