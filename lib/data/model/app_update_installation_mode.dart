/// Describes how an installer launched by the application reports its result.
enum AppUpdateInstallationMode {
  /// The native installer channel reports the installation result after the
  /// application restarts.
  nativeResult,

  /// The system package installer performs the installation. The result is
  /// reconciled from the installed version after the application restarts.
  versionReconciliation,
}
