import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:trusttunnel/data/model/locale_type.dart';

void main() {
  group('fromLocale', () {
    test('matches by language when the country differs', () {
      expect(LocaleType.fromLocale(const Locale('en', 'US')), LocaleType.en);
      expect(LocaleType.fromLocale(const Locale('de', 'AT')), LocaleType.de);
      expect(LocaleType.fromLocale(const Locale('ja', 'JP')), LocaleType.ja);
    });

    test('returns null for an unsupported language', () {
      expect(LocaleType.fromLocale(const Locale('uk', 'UA')), isNull);
    });

    test('maps Chinese regions and scripts to the matching variant', () {
      expect(LocaleType.fromLocale(const Locale.fromSubtags(languageCode: 'zh', countryCode: 'CN')), LocaleType.zhCn);
      expect(LocaleType.fromLocale(const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW')), LocaleType.zhTw);
      expect(LocaleType.fromLocale(const Locale.fromSubtags(languageCode: 'zh', countryCode: 'HK')), LocaleType.zhTw);
      expect(LocaleType.fromLocale(const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')), LocaleType.zhTw);
      expect(LocaleType.fromLocale(const Locale.fromSubtags(languageCode: 'zh')), LocaleType.zhCn);
    });

    test('prefers an explicit Chinese script over the region', () {
      expect(
        LocaleType.fromLocale(
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'TW'),
        ),
        LocaleType.zhCn,
      );
      expect(
        LocaleType.fromLocale(
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'CN'),
        ),
        LocaleType.zhTw,
      );
    });
  });
}
