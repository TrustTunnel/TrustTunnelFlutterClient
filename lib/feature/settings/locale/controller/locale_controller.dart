import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/data/repository/locale_repository.dart';
import 'package:trusttunnel/feature/settings/locale/controller/locale_state.dart';

/// Owns the locale selected by the user.
final class LocaleController extends BaseStateController<LocaleState> with SequentialControllerHandler {
  static const List<LocaleType> _supportedLocaleTypes = [
    LocaleType.system,
    LocaleType.en,
    LocaleType.de,
    LocaleType.es,
    LocaleType.fr,
    LocaleType.tr,
    LocaleType.ru,
    LocaleType.zhCn,
    LocaleType.zhTw,
    LocaleType.ja,
    LocaleType.id,
    LocaleType.da,
    LocaleType.gaIe,
    LocaleType.it,
    LocaleType.nl,
    LocaleType.pl,
    LocaleType.sk,
    LocaleType.fi,
    LocaleType.bg,
  ];

  final LocaleRepository _repository;

  LocaleController({
    required this._repository,
    required LocaleType initialSelectedLocaleType,
  }) : super(
         initialState: LocaleState.idle(
           locales: _supportedLocaleTypes,
           pickedLocaleType: initialSelectedLocaleType,
         ),
       );

  /// Persists [localeType] and updates the selected option.
  void setLocale(LocaleType localeType) => handle(
    () async {
      setState(
        LocaleState.loading(
          locales: state.locales,
          pickedLocaleType: state.pickedLocaleType,
        ),
      );

      await _repository.setSelectedLocaleType(localeType);

      setState(
        LocaleState.idle(
          locales: state.locales,
          pickedLocaleType: localeType,
        ),
      );
    },
    completionHandler: _onCompleted,
  );

  void _onCompleted() => setState(
    LocaleState.idle(
      locales: state.locales,
      pickedLocaleType: state.pickedLocaleType,
    ),
  );
}
