/// Messenger aspects used by the app's snack bar layers.
abstract final class AppMessengerAspects {
  /// Navigation-level layer shared by global notifications and tray actions.
  static const navigation = 'navigation';

  /// Servers tab.
  static const servers = 'servers';

  /// Feedback inside the server form.
  static const serverDetails = 'server_details';

  /// Routing tab and its dialogs.
  static const routing = 'routing';

  /// Routing profile details screen.
  static const routingDetails = 'routing_details';

  /// Settings tab.
  static const settings = 'settings';

  /// Automatic subscription refresh settings.
  static const subscriptionRefreshSettings = 'subscription_refresh_settings';

  /// App logging screen.
  static const appLogging = 'app_logging';

  /// Launch and connection settings screen.
  static const launchAndConnection = 'launch_and_connection';
}
