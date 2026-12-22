import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale_names/locale_names.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('trusttunnel/locale_names');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('sends unique language tags and returns platform names', () async {
    MethodCall? capturedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          capturedCall = call;

          return <String, String>{'uk': 'українська'};
        });

    final names = await const LocaleNames().getLanguageNames(['uk', 'uk']);

    expect(capturedCall?.method, 'getLanguageNames');
    expect(capturedCall?.arguments, {
      'tags': ['uk'],
    });
    expect(names, {'uk': 'українська'});
  });

  test('does not call the platform for an empty tag list', () async {
    var callCount = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          callCount++;

          return <String, String>{};
        });

    final names = await const LocaleNames().getLanguageNames(const []);

    expect(names, isEmpty);
    expect(callCount, 0);
  });

  test('ignores non-string platform values', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          return <Object?, Object?>{'uk': 'українська', 'fr': 42};
        });

    final names = await const LocaleNames().getLanguageNames(['uk', 'fr']);

    expect(names, {'uk': 'українська'});
  });
}
