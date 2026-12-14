import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:trusttunnel/common/controller/widget/state_consumer.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/feature/settings/locale/controller/locale_controller.dart';
import 'package:trusttunnel/feature/settings/locale/controller/locale_state.dart';
import 'package:trusttunnel/feature/settings/locale/controller/system_locale_controller.dart';
import 'package:trusttunnel/feature/settings/locale/controller/system_locale_state.dart';
import 'package:trusttunnel/feature/settings/locale/widgets/scope/locale_scope_controller.dart';

/// Provides the locale controller to the widget tree.
///
/// The scope is placed above `MaterialApp` so the app locale is defined at the
/// root of the widget tree. It follows runtime device locale changes.
class LocaleScope extends StatefulWidget {
  /// Locale selection restored at startup.
  final LocaleType initialSelectedLocaleType;

  /// The widget below this widget in the tree.
  final Widget child;

  const LocaleScope({
    required this.initialSelectedLocaleType,
    required this.child,
    super.key,
  });

  /// Returns the locale controller from [context].
  ///
  /// When [listen] is `true`, [context] rebuilds whenever the locale state changes.
  static LocaleScopeController of(BuildContext context, {bool listen = true}) =>
      (listen
          ? context.dependOnInheritedWidgetOfExactType<_InheritedLocaleScope>()
          : context.getElementForInheritedWidgetOfExactType<_InheritedLocaleScope>()?.widget
                as _InheritedLocaleScope?) ??
      _notFoundInheritedWidgetOfExactType();

  @override
  State<LocaleScope> createState() => _LocaleScopeState();

  static Never _notFoundInheritedWidgetOfExactType() => throw ArgumentError(
    'Out of scope, not found inherited widget a _InheritedLocaleScope of the exact type',
    'out_of_scope',
  );
}

class _LocaleScopeState extends State<LocaleScope> with WidgetsBindingObserver {
  late final LocaleController _controller;
  late final SystemLocaleController _systemController;

  static const _defaultLocaleType = LocaleType.en;

  @override
  void initState() {
    super.initState();
    final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
    _systemController = SystemLocaleController(
      initialDeviceLocale: deviceLocale,
      repository: context.repositoryFactory.localeNameRepository,
    )..updateDeviceLocale(deviceLocale);

    _controller = LocaleController(
      repository: context.repositoryFactory.localeRepository,
      initialSelectedLocaleType: widget.initialSelectedLocaleType,
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  Widget build(BuildContext context) => StateConsumer<SystemLocaleController, SystemLocaleState>(
    controller: _systemController,
    listener: (_, _, previousState, currentState) {
      if (previousState.deviceLocale == currentState.deviceLocale) {
        return;
      }

      _followSystemLocale(previousState.deviceLocale);
    },
    builder: (context, systemState, child) => StateConsumer<LocaleController, LocaleState>(
      controller: _controller,
      builder: (context, localeState, _) {
        final matchedSystemLocaleType = LocaleType.fromLocale(systemState.deviceLocale);
        final resolvedSystemLocaleType = matchedSystemLocaleType ?? _defaultLocaleType;
        final pickedLocaleType = localeState.pickedLocaleType;

        final parsedLocales = _parsedLocales(localeState.locales, resolvedSystemLocaleType);
        final displayedPickedLocaleType = pickedLocaleType == resolvedSystemLocaleType
            ? LocaleType.system
            : pickedLocaleType;

        return _InheritedLocaleScope(
          isSystemLocaleSupported: matchedSystemLocaleType != null,
          pickedLocale: displayedPickedLocaleType,
          locale: _parsedLocale(pickedLocaleType, resolvedSystemLocaleType),
          locales: parsedLocales,
          systemLocaleName: systemState.nativeName ?? resolvedSystemLocaleType.nativeName!,
          setLocale: (localeType) => _setLocale(localeType),
          child: child!,
        );
      },
      child: child,
    ),
    child: widget.child,
  );

  @override
  void didChangeLocales(List<Locale>? locales) {
    final deviceLocale = locales?.firstOrNull;

    if (deviceLocale != null) {
      _systemController.updateDeviceLocale(deviceLocale);
    }
  }

  void _followSystemLocale(Locale previousDeviceLocale) {
    final previousResolvedLocaleType = LocaleType.fromLocale(previousDeviceLocale) ?? _defaultLocaleType;

    if (_controller.state.pickedLocaleType == previousResolvedLocaleType) {
      _setLocale(LocaleType.system);
    }
  }

  List<LocaleType> _parsedLocales(List<LocaleType> locales, LocaleType resolvedSystemLocaleType) => [
    for (final localeType in locales)
      if (localeType != resolvedSystemLocaleType) localeType,
  ];

  Locale _parsedLocale(LocaleType pickedLocaleType, LocaleType resolvedSystemLocaleType) {
    final resultLocaleType = pickedLocaleType == LocaleType.system ? resolvedSystemLocaleType : pickedLocaleType;

    return resultLocaleType.value ?? LocaleType.en.value!;
  }

  void _setLocale(LocaleType localeType) => _controller.setLocale(localeType);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _systemController.dispose();
    _controller.dispose();
    super.dispose();
  }
}

class _InheritedLocaleScope extends InheritedWidget implements LocaleScopeController {
  @override
  final List<LocaleType> locales;

  @override
  final LocaleType pickedLocale;

  @override
  final String systemLocaleName;

  @override
  final bool isSystemLocaleSupported;

  @override
  final Locale locale;

  @override
  final void Function(LocaleType localeType) setLocale;

  const _InheritedLocaleScope({
    required this.locales,
    required this.systemLocaleName,
    required this.setLocale,
    required this.pickedLocale,
    required this.isSystemLocaleSupported,
    required this.locale,
    required super.child,
  });

  @override
  bool updateShouldNotify(covariant _InheritedLocaleScope oldWidget) =>
      !listEquals(locales, oldWidget.locales) ||
      systemLocaleName != oldWidget.systemLocaleName ||
      pickedLocale != oldWidget.pickedLocale ||
      isSystemLocaleSupported != oldWidget.isSystemLocaleSupported ||
      locale != oldWidget.locale;
}
