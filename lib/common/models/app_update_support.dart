import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/constants/app_update_constants.dart';

/// Whether the application can install updates by itself on this device.
///
/// Google Play owns updates for Play-distributed builds, so such installations
/// are never updated in-app even though Android itself is supported.
@immutable
final class AppUpdateSupport {
  /// Platform that distributes updates, or `null` when in-app updates are not
  /// implemented for the current platform.
  final AppUpdatePlatform? platform;

  /// Whether the application was installed from Google Play.
  final bool installedFromGooglePlay;

  const AppUpdateSupport({
    required this.platform,
    required this.installedFromGooglePlay,
  });

  /// Whether in-app updates are available for this installation.
  bool get isSupported => platform != null && !installedFromGooglePlay;

  @override
  int get hashCode => Object.hashAll([
    platform,
    installedFromGooglePlay,
  ]);

  @override
  String toString() => 'AppUpdateSupport(platform: $platform, installedFromGooglePlay: $installedFromGooglePlay)';

  @override
  bool operator ==(Object other) =>
      other is AppUpdateSupport &&
      other.platform == platform &&
      other.installedFromGooglePlay == installedFromGooglePlay;
}
