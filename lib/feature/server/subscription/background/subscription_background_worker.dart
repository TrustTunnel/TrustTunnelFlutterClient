import 'package:adguard_logger/adguard_logger.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trusttunnel/data/database/app_database.dart';
import 'package:trusttunnel/data/datasources/local_sources/saved_subscription_datasource_impl.dart';
import 'package:trusttunnel/data/datasources/local_sources/subscription_refresh_settings_datasource_impl.dart';
import 'package:trusttunnel/data/datasources/native_sources/subscription_datasource_impl.dart';
import 'package:trusttunnel/data/model/subscription_refresh_reason.dart';
import 'package:trusttunnel/data/repository/saved_subscription_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/background/subscription_background_scheduler.dart';
import 'package:trusttunnel/feature/server/subscription/domain/service/subscription_refresh_operation_service.dart';
import 'package:vpn_plugin/platform_api.g.dart';
import 'package:workmanager/workmanager.dart';

/// Installs the Android WorkManager callback in its background engine.
@pragma('vm:entry-point')
void subscriptionAndroidBackgroundEntry() {
  Workmanager().executeTask((_, _) async {
    final succeeded = await _refreshSubscriptionsInBackground();
    if (!succeeded) {
      await SubscriptionBackgroundScheduler.scheduleTask(
        DateTime.now().toUtc().add(const Duration(minutes: 5)),
        worker: true,
      );
    }

    // WorkManager should not apply its own exponential retry schedule.
    return true;
  });
}

/// Runs an iOS refresh in the headless engine created by the app delegate.
@pragma('vm:entry-point')
Future<void> subscriptionIosBackgroundEntry() async {
  final success = await _refreshSubscriptionsInBackground();
  await SubscriptionBackgroundScheduler.completeIosTask(success);
}

Future<bool> _refreshSubscriptionsInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  String stage = 'initialization';
  try {
    final preferences = await SharedPreferences.getInstance();
    final subscriptions = SubscriptionRepositoryImpl(
      dataSource: SubscriptionDataSourceImpl(platformApi: ISubscription()),
      refreshSettingsDataSource: SubscriptionRefreshSettingsDataSourceImpl(preferences: preferences),
    );
    final servers = SavedSubscriptionRepositoryImpl(
      savedSubscriptionDataSource: SavedSubscriptionDataSourceImpl(database: database),
    );
    final refreshOperation = SubscriptionRefreshOperationService(servers: servers, subscriptions: subscriptions);
    final interval = await subscriptions.getRefreshInterval();
    if (interval.duration == null) {
      await SubscriptionBackgroundScheduler.scheduleTask(null, worker: true);

      return true;
    }

    stage = 'reading subscriptions';
    final savedSubscriptions = await servers.getSubscriptions();
    DateTime? nextBackgroundRefreshAt;
    for (final subscription in savedSubscriptions) {
      final serverId = subscription.server.id;
      stage = 'checking interval';
      final latestInterval = await subscriptions.getRefreshInterval();
      if (latestInterval.duration == null) {
        await SubscriptionBackgroundScheduler.scheduleTask(null, worker: true);

        return true;
      }
      stage = 'refreshing subscription';
      await refreshOperation.run(
        serverId: serverId,
        interval: latestInterval,
        reason: SubscriptionRefreshReason.automatic,
        shouldDeferEndpointReplacement: () => true,
      );
      stage = 'reading schedule';
      final snapshot = await servers.getSubscription(serverId);
      if (snapshot == null) {
        continue;
      }
      final refreshAt = snapshot.schedule.nextRefreshAt(
        now: DateTime.now().toUtc(),
        lastFetchedAt: snapshot.server.serverData.subscriptionLastFetchedAt,
        interval: latestInterval,
      );
      if (refreshAt != null && (nextBackgroundRefreshAt == null || refreshAt.isBefore(nextBackgroundRefreshAt))) {
        nextBackgroundRefreshAt = refreshAt;
      }
    }

    stage = 'scheduling next refresh';
    await SubscriptionBackgroundScheduler.scheduleTask(nextBackgroundRefreshAt, worker: true);

    return true;
  } on Object catch (error, stackTrace) {
    logger.logWarning(
      'Background subscription task failed during $stage (${error.runtimeType})',
      stackTrace: stackTrace,
    );

    return false;
  } finally {
    await database.close();
  }
}
