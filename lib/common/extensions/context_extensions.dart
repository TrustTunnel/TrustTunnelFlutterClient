import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/theme_extensions.dart';
import 'package:trusttunnel/common/router/app_route.dart';
import 'package:trusttunnel/common/router/app_routes.dart';
import 'package:trusttunnel/common/router/page/route/popup_route.dart';
import 'package:trusttunnel/common/utils/common_utils.dart';
import 'package:trusttunnel/data/model/breakpoint.dart';
import 'package:trusttunnel/di/model/dependency_factory.dart';
import 'package:trusttunnel/di/model/repository_factory.dart';
import 'package:trusttunnel/di/widgets/dependency_scope.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/model/messenger_action.dart';
import 'package:trusttunnel/feature/snack_bar_messenger/snack_bar_messenger_scope.dart';
import 'package:trusttunnel/widgets/arb_parser/arb_parser.dart';
import 'package:trusttunnel/widgets/custom_snack_bar.dart';

extension ScreenTypeExtension on BuildContext {
  Breakpoint get breakpoint => CommonUtils.getBreakpointByWidth(MediaQuery.of(this).size.width);

  bool get isMobileBreakpoint => breakpoint == Breakpoint.XS;
}

extension MediaQueryExtension on BuildContext {
  double get scaleFactor => MediaQuery.of(this).textScaler.scale(1.0);
}

extension DependencyExtension on BuildContext {
  DependencyFactory get dependencyFactory => DependencyScope.getDependenciesFactory(this);

  RepositoryFactory get repositoryFactory => DependencyScope.getRepositoryFactory(this);
}

extension ThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);

  TextTheme get textTheme => Theme.of(this).textTheme;

  CustomColors get colors => Theme.of(this).extension<CustomColors>()!;
}

extension SnackBarExtension on BuildContext {
  /// Shows an informational snack bar in the messenger with [messengerAspect].
  ///
  /// Returns the id of the displayed snack bar. Pass [snackBarId] to hide it
  /// later with [hideSnackBar].
  SnackBarId showInfoSnackBar({
    required MessengerAspect messengerAspect,
    required String message,
    bool showCloseIcon = true,
    SnackBarBehavior behavior = SnackBarBehavior.fixed,
    EdgeInsetsGeometry? margin,
    List<Widget> trailingActions = const [],
    Duration? duration,
    SnackBarAction? action,
    SnackBarId? snackBarId,
  }) {
    final host = SnackBarMessengerScope.of(this);
    final id = snackBarId ?? UniqueKey().toString();

    final snackBar = CustomSnackBar(
      key: UniqueKey(),
      content: ArbParser(
        data: message,
      ),
      behavior: behavior,
      margin: margin,
      duration: duration ?? const Duration(milliseconds: 4000),
      showCloseIcon: showCloseIcon,
      trailingActions: trailingActions,
      action: action,
    );

    host.showSnackBar(
      aspect: messengerAspect,
      snackBar: snackBar,
      snackBarId: id,
    );

    return id;
  }

  /// Hides the snack bar with [snackBarId] from the messenger with [messengerAspect].
  void hideSnackBar({
    required MessengerAspect messengerAspect,
    required SnackBarId snackBarId,
  }) => SnackBarMessengerScope.of(this).hideSnackBar(
    aspect: messengerAspect,
    snackBarId: snackBarId,
  );
}

/// Fallback route name for screens that are not registered in [AppRoutes]
String _routeNameFor(Widget widget) => widget.runtimeType.toString();

extension NavigatorExtension on BuildContext {
  void pop<T>({T? result}) => Navigator.of(this).pop(result);

  Future<T?> push<T extends Object?>(
    Widget widget, {
    AppRoute? route,
  }) => Navigator.of(this).push(
    MaterialPageRoute<T>(
      settings: route?.settings ?? RouteSettings(name: _routeNameFor(widget)),
      builder: (_) => widget,
    ),
  );
}

extension RouterExtension on BuildContext {
  /// Pushes a new [PopUpRoute] and pops the current route off the navigator stack if [replace] is true.
  /// Before setting [replace] to true, ensure that the top route is a [PopUpRoute].
  Future<T?> pushPopUp<T extends Object?>(
    Widget widget, {
    AppRoute? route,
    bool fullScreen = true,
    Duration? transitionDuration,
    Duration? reverseTransitionDuration,
    bool replace = false,
    bool rootNavigator = true,
  }) {
    final actualNavigator = Navigator.of(this, rootNavigator: rootNavigator);
    final routeSettings = route?.settings ?? RouteSettings(name: _routeNameFor(widget));

    final result = replace
        ? actualNavigator.pushReplacement<T, dynamic>(
            PopUpRoute(
              settings: routeSettings,
              builder: (context) => widget,
              context: this,
              fullScreenDialog: fullScreen,
              transitionDuration: transitionDuration,
              reverseTransitionDuration: reverseTransitionDuration,
            ),
          )
        : actualNavigator.push<T>(
            PopUpRoute(
              settings: routeSettings,
              builder: (context) => widget,
              context: this,
              fullScreenDialog: fullScreen,
              transitionDuration: transitionDuration,
              reverseTransitionDuration: reverseTransitionDuration,
            ),
          );

    return result;
  }
}
