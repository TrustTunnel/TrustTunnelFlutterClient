import 'package:locale_names/locale_names.dart';
import 'package:trusttunnel/data/datasources/locale_name_datasource.dart';

class LocaleNameDataSourceImpl implements LocaleNameDataSource {
  final LocaleNames _localeNames;

  LocaleNameDataSourceImpl({required this._localeNames});

  @override
  Future<Map<String, String>> getLanguageNames(Iterable<String> languageCodes) =>
      _localeNames.getLanguageNames(languageCodes);
}
