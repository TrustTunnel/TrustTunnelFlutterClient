import 'package:flutter/foundation.dart';

abstract class KillSwitchService {
  /// Whether the app exposes a configurable Kill Switch on [platform].
  static bool isAvailable(TargetPlatform platform) => switch (platform) {
    TargetPlatform.iOS || TargetPlatform.macOS || TargetPlatform.windows => true,
    TargetPlatform.android => false,
    _ => false,
  };
}
