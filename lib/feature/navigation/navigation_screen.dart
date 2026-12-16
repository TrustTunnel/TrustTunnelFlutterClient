import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/common/logging/observers/logging_navigator_observer.dart';
import 'package:trusttunnel/common/router/app_route.dart';
import 'package:trusttunnel/common/router/app_routes.dart';
import 'package:trusttunnel/common/utils/navigation_utils.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/deep_link/deep_link_scope.dart';
import 'package:trusttunnel/feature/navigation/widgets/custom_navigation_rail.dart';
import 'package:trusttunnel/feature/navigation/widgets/navigation_route_observer.dart';
import 'package:trusttunnel/feature/routing/routing/widgets/routing_screen.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/server_details_popup.dart';
import 'package:trusttunnel/feature/server/servers/widget/servers_screen.dart';
import 'package:trusttunnel/feature/settings/app_version_and_updating/widgets/app_update_notification_listener.dart';
import 'package:trusttunnel/feature/settings/app_version_and_updating/widgets/app_version_screen.dart';
import 'package:trusttunnel/feature/settings/app_version_and_updating/widgets/scope/app_version_and_updating_scope.dart';
import 'package:trusttunnel/feature/settings/app_version_and_updating/widgets/scope/app_version_and_updating_scope_controller.dart';
import 'package:trusttunnel/feature/settings/logs_manager/widgets/scope/logs_manager_scope.dart';
import 'package:trusttunnel/feature/settings/query_log/widgets/query_log_screen.dart';
import 'package:trusttunnel/feature/settings/settings/settings_screen.dart';
import 'package:trusttunnel/feature/tray_menu/widgets/tray_menu_scope.dart';
import 'package:trusttunnel/feature/vpn/widgets/vpn_scope.dart';
import 'package:trusttunnel/widgets/common/scaffold_messenger_provider.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  bool _openingAppVersion = false;
  final ValueNotifier<int> _selectedTabNotifier = ValueNotifier(0);
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final LoggingNavigatorObserver _loggingNavigatorObserver;
  late final NavigationRouteObserver _routeObserver;

  ServerData? _deepLinkData;
  PageRoute<dynamic>? _activeAppVersionRoute;
  AppVersionAndUpdatingScopeController? _updatesController;

  /// Shows feedback for VPN operation errors handled in [VpnScope] above the [MaterialApp].
  Listenable? _vpnOperationErrorListenable;

  @override
  void initState() {
    super.initState();
    _loggingNavigatorObserver = LoggingNavigatorObserver(
      navigatorName: 'navigation',
    );
    _routeObserver = NavigationRouteObserver(onTopRouteChanged: _onTopRouteChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final vpnOperationErrorListenable = VpnScope.operationErrorsOf(context);
    if (!identical(_vpnOperationErrorListenable, vpnOperationErrorListenable)) {
      _vpnOperationErrorListenable?.removeListener(_onVpnOperationError);
      _vpnOperationErrorListenable = vpnOperationErrorListenable;
      _vpnOperationErrorListenable?.addListener(_onVpnOperationError);
    }

    _updatesController = AppVersionAndUpdatingScope.controllerOf(
      context: context,
      listen: false,
    );

    final fetchedDeepLink = DeepLinkScope.of(context).deepLinkData;
    if (_deepLinkData != fetchedDeepLink) {
      _deepLinkData = fetchedDeepLink;
      if (fetchedDeepLink != null) {
        // A stack reset can change the root navigator above this widget.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _deepLinkData != fetchedDeepLink) {
            return;
          }

          unawaited(_setTabRoute(0, deepLinkData: fetchedDeepLink));
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => LogsManagerScope(
    child: TrayMenuScope(
      onRouteRequested: _openRouteFromTray,
      child: ColoredBox(
        color: context.colors.background,
        child: SafeArea(
          right: false,
          bottom: false,
          left: false,
          child: Scaffold(
            primary: false,
            backgroundColor: context.colors.backgroundSystem,
            body: SafeArea(
              top: false,
              child: context.isMobileBreakpoint
                  ? _getContent()
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ValueListenableBuilder(
                          valueListenable: _selectedTabNotifier,
                          builder: (context, index, _) => CustomNavigationRail(
                            selectedIndex: index,
                            onUpdatePressed: () => _openRouteFromTray(AppRoutes.appVersion),
                            onDestinationSelected: _onDestinationSelected,
                            destinations: NavigationUtils.getNavigationRailDestinations(context),
                          ),
                        ),
                        Expanded(
                          child: _getContent(),
                        ),
                      ],
                    ),
            ),
            bottomNavigationBar: context.isMobileBreakpoint
                ? ValueListenableBuilder(
                    valueListenable: _selectedTabNotifier,
                    builder: (context, index, _) => SafeArea(
                      child: NavigationBar(
                        selectedIndex: index,
                        onDestinationSelected: _onDestinationSelected,
                        destinations: NavigationUtils.getBottomNavigationDestinations(context),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
    ),
  );

  // TODO: Make navigator works with deeplink in right way
  // Konstantin Gorynin <k.gorynin@adguard.com>, 31 March 2026
  Widget getScreenByIndex(
    int selectedIndex, {
    ServerData? deepLinkData,
  }) => switch (selectedIndex) {
    0 => ServersScreen(
      deepLinkData: deepLinkData,
    ),
    1 => const RoutingScreen(),
    2 => const SettingsScreen(),
    _ => throw Exception('Invalid index: $selectedIndex'),
  };

  void _onVpnOperationError() {
    if (!mounted) {
      return;
    }

    context.showInfoSnackBar(message: context.ln.somethingWentWrongSnackbar);
  }

  Widget _getContent() => ScaffoldMessenger(
    child: AppUpdateNotificationListener(
      child: Scaffold(
        backgroundColor: context.colors.backgroundSystem,
        body: NavigatorPopHandler(
          onPopWithResult: (_) => _navigatorKey.currentState!.maybePop(),
          child: Navigator(
            key: _navigatorKey,
            observers: [
              _loggingNavigatorObserver,
              _routeObserver,
            ],
            onGenerateInitialRoutes: (_, _) => [
              PageRouteBuilder(
                settings: AppRoutes.servers.settings,
                pageBuilder: (
                  context,
                  animation,
                  secondaryAnimation,
                ) => const ServersScreen(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void _onTopRouteChanged(Route<dynamic> route) {
    if (!mounted || route is! PageRoute<dynamic> || identical(route, _activeAppVersionRoute)) {
      return;
    }

    final PageRoute<dynamic>? previousRoute = _activeAppVersionRoute;
    if (previousRoute != null) {
      _updatesController?.resetManualUpdateCheckResult();
    }

    _activeAppVersionRoute = route.settings.name == AppRoutes.appVersion.settings.name ? route : null;
  }

  void _onDestinationSelected(int selectedIndex, {ServerData? deepLinkData}) {
    unawaited(
      _setTabRoute(
        selectedIndex,
        deepLinkData: deepLinkData,
        force: _routeObserver.currentName == AppRoutes.appVersion.settings.name,
      ),
    );
  }

  Future<void> _openRouteFromTray(AppRoute route) async {
    await context.dependencyFactory.appWindowController.showMainWindow();
    if (!mounted) {
      return;
    }

    switch (route) {
      case AppRoutes.servers:
        await _setTabRoute(
          0,
          force: true,
        );
      case AppRoutes.routing:
        await _setTabRoute(
          1,
          force: true,
        );
      case AppRoutes.settings:
        await _setTabRoute(
          2,
          force: true,
        );
      case AppRoutes.serverDetails:
        await _setTabRoute(
          0,
          force: true,
        );
        await _pushOnInnerNavigator(
          widget: const ServerDetailsPopUp(),
          route: AppRoutes.serverDetails,
        );
      case AppRoutes.appVersion:
        final bool alreadyOpeningAppVersion =
            _openingAppVersion || _routeObserver.currentName == AppRoutes.appVersion.settings.name;
        if (alreadyOpeningAppVersion) {
          return;
        }
        _openingAppVersion = true;

        try {
          _selectedTabNotifier.value = 2;
          unawaited(
            _pushOnInnerNavigator(
              widget: const AppVersionScreen(),
              route: AppRoutes.appVersion,
              clearStack: true,
            ),
          );
        } finally {
          _openingAppVersion = false;
        }
      case AppRoutes.queryLog:
        await _setTabRoute(
          2,
          force: true,
        );
        await _pushOnInnerNavigator(
          widget: const QueryLogScreen(),
          route: AppRoutes.queryLog,
        );
      default:
        return;
    }
  }

  Future<void> _setTabRoute(
    int selectedIndex, {
    ServerData? deepLinkData,
    bool force = false,
  }) async {
    final NavigatorState? navigatorState = _navigatorKey.currentState;
    if (navigatorState == null) {
      return;
    }

    final bool shouldReplaceRootRoute = force || _selectedTabNotifier.value != selectedIndex || deepLinkData != null;
    if (!shouldReplaceRootRoute) {
      if (navigatorState.canPop()) {
        await navigatorState.maybePop();
      }

      return;
    }

    _selectedTabNotifier.value = selectedIndex;
    unawaited(
      _replaceInnerStack(
        navigatorState,
        PageRouteBuilder(
          settings: AppRoutes.byNavigationIndex(selectedIndex).settings,
          pageBuilder:
              (
                context,
                animation,
                secondaryAnimation,
              ) => getScreenByIndex(
                selectedIndex,
                deepLinkData: deepLinkData,
              ),
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        ),
      ),
    );
  }

  Future<T?> _pushOnInnerNavigator<T extends Object?>({
    required Widget widget,
    AppRoute? route,
    bool clearStack = false,
  }) async {
    final navigatorState = _navigatorKey.currentState;
    if (navigatorState == null) {
      return null;
    }

    final parentScaffoldMessenger = ScaffoldMessenger.maybeOf(
      navigatorState.context,
    );

    final MaterialPageRoute<T> pageRoute = MaterialPageRoute<T>(
      settings: route?.settings ?? RouteSettings(name: widget.runtimeType.toString()),
      builder: (innerContext) => ScaffoldMessengerProvider(
        value: parentScaffoldMessenger ?? ScaffoldMessenger.of(innerContext),
        child: widget,
      ),
    );

    return clearStack ? _replaceInnerStack(navigatorState, pageRoute) : navigatorState.push<T>(pageRoute);
  }

  Future<T?> _replaceInnerStack<T extends Object?>(NavigatorState navigator, Route<T> route) {
    Navigator.of(context, rootNavigator: true).popUntil((route) => route is! PopupRoute);

    return navigator.pushAndRemoveUntil(route, (_) => false);
  }

  @override
  void dispose() {
    if (_activeAppVersionRoute != null) {
      _updatesController?.resetManualUpdateCheckResult();
    }

    _vpnOperationErrorListenable?.removeListener(_onVpnOperationError);
    _selectedTabNotifier.dispose();
    super.dispose();
  }
}
