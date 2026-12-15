import 'dart:ui';

import 'package:characters/characters.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/data/repository/locale_name_repository.dart';
import 'package:trusttunnel/feature/settings/locale/controller/system_locale_state.dart';

/// Provides the locale reported by the device and its native name.
final class SystemLocaleController extends BaseStateController<SystemLocaleState> with SequentialControllerHandler {
  final LocaleNameRepository _repository;

  SystemLocaleController({
    required Locale initialDeviceLocale,
    required this._repository,
  }) : super(
         initialState: SystemLocaleState.idle(
           deviceLocale: initialDeviceLocale,
           nativeName: LocaleType.fromLocale(initialDeviceLocale)?.nativeName,
         ),
       );

  /// Replaces the device locale and loads its native name.
  void updateDeviceLocale(Locale deviceLocale) => handle(
    () async {
      setState(
        SystemLocaleState.loading(
          deviceLocale: state.deviceLocale,
          nativeName: state.nativeName,
        ),
      );

      final nativeName = await _nativeNameOf(deviceLocale);

      setState(
        SystemLocaleState.idle(
          deviceLocale: deviceLocale,
          nativeName: nativeName,
        ),
      );
    },
    errorHandler: (error, stackTrace) => setState(
      SystemLocaleState.idle(
        deviceLocale: deviceLocale,
        nativeName: null,
      ),
    ),
    completionHandler: () => setState(
      SystemLocaleState.idle(
        deviceLocale: deviceLocale,
        nativeName: state.nativeName,
      ),
    ),
  );

  Future<String?> _nativeNameOf(Locale deviceLocale) async {
    final supportedLocaleType = LocaleType.fromLocale(deviceLocale);
    if (supportedLocaleType != null) {
      return supportedLocaleType.nativeName;
    }

    final languageCode = deviceLocale.languageCode;

    return _normalize(
      await _repository.getLanguageName(languageCode),
      languageCode: languageCode,
    );
  }

  String? _normalize(String? name, {required String languageCode}) {
    final trimmedName = name?.trim();
    if (trimmedName == null || trimmedName.isEmpty) {
      return null;
    }

    if (trimmedName.toLowerCase() == languageCode.toLowerCase()) {
      return null;
    }

    final firstCharacter = trimmedName.characters.first;

    return firstCharacter.toUpperCase() + trimmedName.substring(firstCharacter.length);
  }
}
