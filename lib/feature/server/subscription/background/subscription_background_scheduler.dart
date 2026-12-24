import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:trusttunnel/feature/server/subscription/background/subscription_background_worker.dart';
import 'package:workmanager/workmanager.dart';

/// Schedules the single mobile task that checks all saved subscriptions.
final class SubscriptionBackgroundScheduler {
  static const _refreshTaskName = 'com.adguard.TrustTunnel.subscription-refresh';
  static const _iosRefreshChannel = MethodChannel(_refreshTaskName);

  /// Registers the next deadline with the current platform.
  ///
  /// An Android [worker] appends its successor so it can finish its own job.
  static Future<void> scheduleTask(DateTime? due, {bool worker = false}) async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        if (due == null) {
          if (!worker) {
            await Workmanager().cancelByUniqueName(_refreshTaskName);
          }

          return;
        }
        final delay = due.difference(DateTime.now().toUtc());
        await Workmanager().registerOneOffTask(
          _refreshTaskName,
          _refreshTaskName,
          initialDelay: delay.isNegative ? Duration.zero : delay,
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: worker ? ExistingWorkPolicy.update : ExistingWorkPolicy.replace,
        );
      case TargetPlatform.iOS:
        await _iosRefreshChannel.invokeMethod<void>('schedule', due?.millisecondsSinceEpoch);
      default:
        break;
    }
  }

  /// Reports completion to the iOS system task that owns the background engine.
  static Future<void> completeIosTask(bool success) => _iosRefreshChannel.invokeMethod<void>('complete', success);

  bool _hasInitializedSchedule = false;

  DateTime? _nextRefreshAt;

  /// Updates the system task to run no earlier than [due], or cancels it.
  Future<void> schedule(DateTime? due) async {
    if (_hasInitializedSchedule && _nextRefreshAt == due) {
      return;
    }

    try {
      if (defaultTargetPlatform == TargetPlatform.android && !_hasInitializedSchedule) {
        await Workmanager().initialize(subscriptionAndroidBackgroundEntry);
      }
      await scheduleTask(due);
      _nextRefreshAt = due;
      _hasInitializedSchedule = true;
    } on Exception catch (_, stackTrace) {
      logger.logWarning('Could not update the system subscription task', stackTrace: stackTrace);
    }
  }
}
