import 'package:flutter_test/flutter_test.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/data/repository/locale_repository.dart';
import 'package:trusttunnel/feature/settings/locale/controller/locale_controller.dart';

void main() {
  test('exposes System first followed by the supported locales', () {
    final controller = LocaleController(
      repository: _FakeLocaleRepository(),
      initialSelectedLocaleType: LocaleType.system,
    );
    addTearDown(controller.dispose);

    expect(controller.state.locales, [
      LocaleType.system,
      LocaleType.en,
      LocaleType.ru,
      LocaleType.tr,
      LocaleType.de,
      LocaleType.fr,
      LocaleType.es,
      LocaleType.zhCn,
      LocaleType.zhTw,
      LocaleType.ja,
    ]);
    expect(controller.state.pickedLocaleType, LocaleType.system);
  });

  test('restores the persisted locale', () {
    final controller = LocaleController(
      repository: _FakeLocaleRepository(),
      initialSelectedLocaleType: LocaleType.ja,
    );
    addTearDown(controller.dispose);

    expect(controller.state.pickedLocaleType, LocaleType.ja);
  });

  test('persists an explicitly selected locale', () async {
    final repository = _FakeLocaleRepository();
    final controller = LocaleController(
      repository: repository,
      initialSelectedLocaleType: LocaleType.system,
    );
    addTearDown(controller.dispose);

    controller.setLocale(LocaleType.ja);
    await _waitUntilIdle(controller);

    expect(repository.selectedLocaleType, LocaleType.ja);
    expect(controller.state.pickedLocaleType, LocaleType.ja);
  });

  test('keeps the previous locale and stops loading when persisting fails', () async {
    final repository = _FakeLocaleRepository()..shouldFail = true;
    final controller = LocaleController(
      repository: repository,
      initialSelectedLocaleType: LocaleType.fr,
    );
    addTearDown(controller.dispose);

    controller.setLocale(LocaleType.ja);
    await _waitUntilIdle(controller);

    expect(controller.state.loading, isFalse);
    expect(controller.state.pickedLocaleType, LocaleType.fr);
  });
}

Future<void> _waitUntilIdle(LocaleController controller) async {
  while (controller.isProcessing) {
    await Future<void>.delayed(Duration.zero);
  }

  await Future<void>.delayed(Duration.zero);
}

final class _FakeLocaleRepository implements LocaleRepository {
  LocaleType selectedLocaleType = LocaleType.system;

  bool shouldFail = false;

  @override
  Future<LocaleType> getSelectedLocaleType() async => selectedLocaleType;

  @override
  Future<void> setSelectedLocaleType(LocaleType localeType) async {
    if (shouldFail) {
      throw Exception('Failed to persist the locale.');
    }

    selectedLocaleType = localeType;
  }
}
