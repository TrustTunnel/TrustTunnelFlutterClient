import 'package:trusttunnel/common/router/app_route.dart';

abstract final class AppRoutes {
  static const AppRoute routing = AppRoute('RoutingScreen');
  static const AppRoute settings = AppRoute('SettingsScreen');
  static const AppRoute appVersion = AppRoute('AppVersionScreen');
  static const AppRoute queryLog = AppRoute('QueryLogScreen');
  static const AppRoute unknown = AppRoute('UnknownScreen');

  // Server
  static const AppRoute servers = AppRoute('ServersScreen');
  static const AppRoute serverDetails = AppRoute('ServerDetailsPopUp');
  static const AppRoute serverAddChoice = AppRoute('ServerAddChoiceScreen');
  static const AppRoute serverSubscriptionLink = AppRoute('ServerSubscriptionLinkScreen');
  static const AppRoute serverSubscriptionCredentials = AppRoute('ServerSubscriptionCredentialsScreen');
  static const AppRoute subscriptionRefreshSettings = AppRoute('SubscriptionRefreshSettingsScreen');

  static AppRoute byNavigationIndex(int selectedIndex) => switch (selectedIndex) {
    0 => servers,
    1 => routing,
    2 => settings,
    _ => unknown,
  };
}
