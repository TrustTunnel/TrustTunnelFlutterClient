import 'package:flutter/foundation.dart';

enum AppUpdatePlatform {
  windows('TrustTunnel-windows', 'exe'),
  android('TrustTunnel-android', 'apk');

  final String _assetName;
  final String _fileExtension;

  const AppUpdatePlatform(this._assetName, this._fileExtension);

  /// Release asset name, for example `TrustTunnel-windows.exe`.
  String get assetFileName => '$_assetName.$_fileExtension';

  /// File name suffix, including the leading dot.
  String get fileSuffix => '.$_fileExtension';

  static AppUpdatePlatform? fromTargetPlatform(TargetPlatform platform) => switch (platform) {
    TargetPlatform.windows => AppUpdatePlatform.windows,
    TargetPlatform.android => AppUpdatePlatform.android,
    _ => null,
  };

  static AppUpdatePlatform? get current => fromTargetPlatform(defaultTargetPlatform);

  static bool get isSupported => current != null;
}

abstract final class AppUpdateConstants {
  static const String repositoryName = 'TrustTunnel/TrustTunnelFlutterClient';
  static const String releasesUrl = 'https://api.github.com/repos/$repositoryName/releases';
  static const Duration requestTimeout = Duration(seconds: 30);
  static const Duration checkInterval = Duration(hours: 6);
  static const String googlePlayPackageName = 'com.android.vending';
}
