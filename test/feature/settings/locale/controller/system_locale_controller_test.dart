import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:trusttunnel/data/repository/locale_name_repository.dart';
import 'package:trusttunnel/feature/settings/locale/controller/system_locale_controller.dart';

void main() {
  test('uses the fixed name of a supported locale', () async {
    final repository = _FakeLocaleNameRepository();
    final controller = _createController(const Locale('fr', 'CA'), repository);
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, 'Français');
    expect(repository.requests, isEmpty);
  });

  test('uses the fixed name of a Chinese device locale', () async {
    final repository = _FakeLocaleNameRepository();
    final controller = _createController(
      const Locale.fromSubtags(languageCode: 'zh', countryCode: 'TW'),
      repository,
    );
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, '繁體中文');
    expect(repository.requests, isEmpty);
  });

  test('loads and normalizes the name of an unsupported locale', () async {
    final repository = _FakeLocaleNameRepository({'uk': 'українська'});
    final controller = _createController(const Locale('uk', 'UA'), repository);
    addTearDown(controller.dispose);

    expect(controller.state.nativeName, isNull);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, 'Українська');
    expect(repository.requests, ['uk']);
  });

  test('capitalizes the first grapheme of a name from outside the BMP', () async {
    final repository = _FakeLocaleNameRepository({'uk': '𐐨abc'});
    final controller = _createController(const Locale('uk', 'UA'), repository);
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, '𐐀abc');
  });

  test('ignores a name that is just the language code', () async {
    final repository = _FakeLocaleNameRepository({'uk': 'UK'});
    final controller = _createController(const Locale('uk', 'UA'), repository);
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, isNull);
  });

  test('keeps the name unknown when the platform has none', () async {
    final controller = _createController(const Locale('uk', 'UA'), _FakeLocaleNameRepository());
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, isNull);
  });

  test('keeps the name unknown when the repository fails and retries later', () async {
    final repository = _FailingLocaleNameRepository();
    final controller = _createController(const Locale('uk', 'UA'), repository);
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, isNull);
    expect(controller.state.loading, isFalse);

    repository.shouldFail = false;
    controller.updateDeviceLocale(controller.state.deviceLocale);
    await _waitUntilIdle(controller);

    expect(controller.state.nativeName, 'Українська');
  });

  test('loads the name of a new device locale', () async {
    final repository = _FakeLocaleNameRepository({'uk': 'українська'});
    final controller = _createController(const Locale('fr'), repository);
    addTearDown(controller.dispose);

    controller.updateDeviceLocale(const Locale('uk', 'UA'));
    await _waitUntilIdle(controller);

    expect(controller.state.deviceLocale, const Locale('uk', 'UA'));
    expect(controller.state.nativeName, 'Українська');
  });
}

SystemLocaleController _createController(Locale deviceLocale, LocaleNameRepository repository) =>
    SystemLocaleController(
      initialDeviceLocale: deviceLocale,
      repository: repository,
    );

Future<void> _waitUntilIdle(SystemLocaleController controller) async {
  while (controller.isProcessing) {
    await Future<void>.delayed(Duration.zero);
  }

  await Future<void>.delayed(Duration.zero);
}

class _FakeLocaleNameRepository implements LocaleNameRepository {
  final Map<String, String> names;
  final List<String> requests = [];

  _FakeLocaleNameRepository([this.names = const {}]);

  @override
  Future<String?> getLanguageName(String languageCode) async {
    requests.add(languageCode);

    return names[languageCode];
  }
}

final class _FailingLocaleNameRepository implements LocaleNameRepository {
  bool shouldFail = true;

  @override
  Future<String?> getLanguageName(String languageCode) async {
    if (shouldFail) {
      throw StateError('Platform channel is unavailable');
    }

    return 'українська';
  }
}
