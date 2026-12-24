import 'package:meta/meta.dart';
import 'package:trusttunnel/common/models/app_update_support.dart';
import 'package:trusttunnel/data/model/locale_type.dart';
import 'package:trusttunnel/data/model/vpn_state.dart';
import 'package:trusttunnel/di/model/dependency_factory.dart';
import 'package:trusttunnel/di/model/repository_factory.dart';

/// Result of the application initialization phase.
///
/// `InitializationResult` groups together all artifacts produced during
/// startup that are required to run the application:
/// - resolved dependency graph ([dependenciesFactory]),
/// - repository layer ([repositoryFactory]),
/// - the initial VPN engine state ([initialVpnState]),
/// - the initial Kill Switch setting ([initialKillSwitchEnabled]),
/// - the server of the saved system profile ([savedVpnProfileServerId]),
/// - the persisted locale selection ([initialSelectedLocaleType]),
/// - in-app update support for this installation ([appUpdateSupport]).
///
/// This object is typically created once during app startup and then passed
/// to the root of the application tree.
///
/// Instances are immutable and use value-based equality.
@immutable
class InitializationResult {
  /// Factory responsible for creating and wiring low-level dependencies.
  final DependencyFactory dependenciesFactory;

  /// Factory responsible for creating repositories used by the app.
  final RepositoryFactory repositoryFactory;

  /// VPN state observed at the end of initialization.
  final VpnState initialVpnState;

  /// Whether Kill Switch is enabled at startup.
  ///
  /// Defaults to `true` when the setting is unavailable, absent, or unreadable.
  final bool initialKillSwitchEnabled;

  /// Server of the saved system profile, or `null` if the profile server is unknown.
  ///
  /// Lets a session started outside the app restore its server on the first frame.
  final String? savedVpnProfileServerId;

  /// Locale selected by the user at startup.
  final LocaleType initialSelectedLocaleType;

  /// Whether the application can update itself on this device.
  ///
  /// Google Play owns updates for Play-distributed builds, so such
  /// installations never update in-app.
  final AppUpdateSupport appUpdateSupport;

  /// Creates a new initialization result.
  const InitializationResult({
    required this.dependenciesFactory,
    required this.repositoryFactory,
    required this.initialVpnState,
    required this.initialKillSwitchEnabled,
    required this.initialSelectedLocaleType,
    this.savedVpnProfileServerId,
    required this.appUpdateSupport,
  });

  @override
  int get hashCode => Object.hashAll([
    dependenciesFactory,
    repositoryFactory,
    initialVpnState,
    initialKillSwitchEnabled,
    savedVpnProfileServerId,
    initialSelectedLocaleType,
    appUpdateSupport,
  ]);

  @override
  String toString() =>
      'InitializationResult('
      'dependenciesFactory: $dependenciesFactory, '
      'repositoryFactory: $repositoryFactory, '
      'initialVpnState: $initialVpnState, '
      'initialKillSwitchEnabled: $initialKillSwitchEnabled, '
      'savedVpnProfileServerId: $savedVpnProfileServerId, '
      'initialSelectedLocaleType: $initialSelectedLocaleType, '
      'appUpdateSupport: $appUpdateSupport'
      ')';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is InitializationResult &&
        other.dependenciesFactory == dependenciesFactory &&
        other.repositoryFactory == repositoryFactory &&
        other.initialVpnState == initialVpnState &&
        other.initialKillSwitchEnabled == initialKillSwitchEnabled &&
        other.savedVpnProfileServerId == savedVpnProfileServerId &&
        other.initialSelectedLocaleType == initialSelectedLocaleType &&
        other.appUpdateSupport == appUpdateSupport;
  }

  /// Creates a copy of this result with the given fields replaced.
  ///
  /// Fields that are not provided retain their original values.
  InitializationResult copyWith({
    DependencyFactory? dependenciesFactory,
    RepositoryFactory? repositoryFactory,
    VpnState? initialVpnState,
    bool? initialKillSwitchEnabled,
    String? savedVpnProfileServerId,
    LocaleType? initialSelectedLocaleType,
    AppUpdateSupport? appUpdateSupport,
  }) => InitializationResult(
    dependenciesFactory: dependenciesFactory ?? this.dependenciesFactory,
    repositoryFactory: repositoryFactory ?? this.repositoryFactory,
    initialVpnState: initialVpnState ?? this.initialVpnState,
    initialKillSwitchEnabled: initialKillSwitchEnabled ?? this.initialKillSwitchEnabled,
    savedVpnProfileServerId: savedVpnProfileServerId ?? this.savedVpnProfileServerId,
    initialSelectedLocaleType: initialSelectedLocaleType ?? this.initialSelectedLocaleType,
    appUpdateSupport: appUpdateSupport ?? this.appUpdateSupport,
  );
}
