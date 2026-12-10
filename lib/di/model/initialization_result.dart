import 'package:meta/meta.dart';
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
/// - the server of the saved system profile ([savedVpnProfileServerId]).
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

  /// Server of the saved system profile, or `null` if the profile server is unknown.
  ///
  /// Lets a session started outside the app restore its server on the first frame.
  final String? savedVpnProfileServerId;

  /// Whether the application was installed from the Google Play Store.
  ///
  /// Play manages updates for such installations, so in-app updates are hidden.
  final bool installedFromGooglePlay;

  /// Creates a new initialization result.
  const InitializationResult({
    required this.dependenciesFactory,
    required this.repositoryFactory,
    required this.initialVpnState,
    this.savedVpnProfileServerId,
    this.installedFromGooglePlay = false,
  });

  @override
  int get hashCode => Object.hash(
    dependenciesFactory,
    repositoryFactory,
    initialVpnState,
    savedVpnProfileServerId,
    installedFromGooglePlay,
  );

  @override
  String toString() =>
      'InitializationResult('
      'dependenciesFactory: $dependenciesFactory, '
      'repositoryFactory: $repositoryFactory, '
      'initialVpnState: $initialVpnState, '
      'savedVpnProfileServerId: $savedVpnProfileServerId, '
      'installedFromGooglePlay: $installedFromGooglePlay'
      ')';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is InitializationResult &&
        other.dependenciesFactory == dependenciesFactory &&
        other.repositoryFactory == repositoryFactory &&
        other.initialVpnState == initialVpnState &&
        other.savedVpnProfileServerId == savedVpnProfileServerId &&
        other.installedFromGooglePlay == installedFromGooglePlay;
  }

  /// Creates a copy of this result with the given fields replaced.
  ///
  /// Fields that are not provided retain their original values.
  InitializationResult copyWith({
    DependencyFactory? dependenciesFactory,
    RepositoryFactory? repositoryFactory,
    VpnState? initialVpnState,
    String? savedVpnProfileServerId,
    bool? installedFromGooglePlay,
  }) => InitializationResult(
    dependenciesFactory: dependenciesFactory ?? this.dependenciesFactory,
    repositoryFactory: repositoryFactory ?? this.repositoryFactory,
    initialVpnState: initialVpnState ?? this.initialVpnState,
    savedVpnProfileServerId: savedVpnProfileServerId ?? this.savedVpnProfileServerId,
    installedFromGooglePlay: installedFromGooglePlay ?? this.installedFromGooglePlay,
  );
}
