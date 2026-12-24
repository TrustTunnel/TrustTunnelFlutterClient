import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
import 'package:trusttunnel/common/utils/subscription_endpoint_codec.dart';
import 'package:trusttunnel/data/database/app_database.dart' as db;
import 'package:trusttunnel/data/database/queries/app_database_server_queries.dart';
import 'package:trusttunnel/data/datasources/saved_subscription_datasource.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_apply_resolution.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_refresh_interval.dart';
import 'package:trusttunnel/data/model/subscription_refresh_result.dart';
import 'package:trusttunnel/data/model/subscription_refresh_schedule.dart';
import 'package:trusttunnel/data/model/subscription_snapshot.dart';

/// Updates subscription metadata and endpoint credentials in one Drift transaction.
final class SavedSubscriptionDataSourceImpl implements SavedSubscriptionDataSource {
  final db.AppDatabase database;

  SavedSubscriptionDataSourceImpl({required this.database});

  @override
  Future<SubscriptionSnapshot?> getSubscription(String id) =>
      _runSubscriptionTransaction(() => _loadSubscriptionSnapshot(id));

  @override
  Future<List<SubscriptionSnapshot>> getSubscriptions() => _runSubscriptionTransaction(() async {
    final rows = await (database.select(database.servers)..where((row) => row.subscriptionUrl.isNotNull())).get();
    final servers = await AppDatabaseServerQueries.loadServers(database: database, rows: rows);

    return [
      for (int index = 0; index < rows.length; index++) _buildSubscriptionSnapshot(rows[index], servers[index]),
    ];
  });

  @override
  Future<SubscriptionRefreshResult> saveRefreshedSubscription({
    required SubscriptionSnapshot original,
    required ServerData fetched,
    required bool Function() shouldDeferEndpointReplacement,
  }) => _runSubscriptionTransaction(() async {
    final id = int.parse(original.server.id);
    final current = await _loadSubscriptionSnapshot(original.server.id);
    if (current == null || !current.hasSameSubscriptionVersion(original)) {
      return SubscriptionRefreshResult.skipped;
    }

    const codec = SubscriptionEndpointCodec();
    final endpoint = fetched.subscriptionEndpoint;
    final bool changed = !current.hasPrimaryEndpoint(endpoint);
    final bool pending = changed && shouldDeferEndpointReplacement();
    final update = database.servers.update()..where((row) => row.id.equals(id));
    if (changed && !pending) {
      await update.write(AppDatabaseServerQueries.endpointValues(fetched));
      await AppDatabaseServerQueries.writeCertificate(
        database: database,
        serverId: id,
        certificate: fetched.certificate,
      );
    }

    await update.write(
      db.ServersCompanion(
        subscriptionLastFetchedAt: Value(fetched.subscriptionLastFetchedAt?.toUtc()),
        pendingSubscriptionEndpoint: Value(pending ? codec.encode(endpoint) : null),
        pendingSubscriptionApplyFailed: Value(
          pending && endpoint == current.pendingEndpoint && current.pendingEndpointApplyFailed,
        ),
        subscriptionLastAttemptAt: const Value(null),
        subscriptionCycleStartedAt: const Value(null),
        subscriptionFailureCount: const Value(0),
        subscriptionLastError: const Value(null),
        subscriptionFailureInterval: const Value(null),
      ),
    );

    if (pending) {
      return SubscriptionRefreshResult.pending;
    }

    return changed ? SubscriptionRefreshResult.updated : SubscriptionRefreshResult.unchanged;
  });

  @override
  Future<void> clearSubscriptionFailures(SubscriptionRefreshInterval interval) async {
    final update = database.servers.update()
      ..where((row) => row.subscriptionFailureInterval.equals(interval.preferenceValue));
    await update.write(
      const db.ServersCompanion(
        subscriptionLastAttemptAt: Value(null),
        subscriptionCycleStartedAt: Value(null),
        subscriptionFailureCount: Value(0),
        subscriptionLastError: Value(null),
        subscriptionFailureInterval: Value(null),
      ),
    );
  }

  @override
  Future<void> saveSubscriptionFailure(SubscriptionSnapshot original, SubscriptionRefreshSchedule schedule) =>
      _runSubscriptionTransaction(() async {
        final current = await _loadSubscriptionSnapshot(original.server.id);
        if (current == null ||
            !current.hasSameSubscriptionVersion(original) ||
            current.schedule.lastAttemptAt != original.schedule.lastAttemptAt) {
          return;
        }

        final update = database.servers.update()..where((row) => row.id.equals(int.parse(original.server.id)));
        await update.write(
          db.ServersCompanion(
            subscriptionLastAttemptAt: Value(schedule.lastAttemptAt),
            subscriptionCycleStartedAt: Value(schedule.cycleStartedAt),
            subscriptionFailureCount: Value(schedule.failureCount),
            subscriptionLastError: Value(schedule.lastError?.sdkCode),
            subscriptionFailureInterval: Value(schedule.failureInterval?.preferenceValue),
          ),
        );
      });

  @override
  Future<bool> saveEndpointApplicationResult({
    required String id,
    required ServerData endpoint,
    required SubscriptionApplyResolution resolution,
    bool Function()? canSaveEndpointResult,
  }) => _runSubscriptionTransaction(() async {
    final parsedId = int.parse(id);
    final row = await _loadServerRowById(parsedId);
    if (row == null || row.subscriptionUrl == null || canSaveEndpointResult?.call() == false) {
      return false;
    }

    final pending = _decodePendingEndpoint(row.pendingSubscriptionEndpoint);
    final matchesPending = pending == endpoint;
    if (!matchesPending && resolution != SubscriptionApplyResolution.confirmConnected) {
      return false;
    }

    final update = database.servers.update()..where((row) => row.id.equals(parsedId));
    if (resolution == SubscriptionApplyResolution.markFailed) {
      await update.write(const db.ServersCompanion(pendingSubscriptionApplyFailed: Value(true)));

      return true;
    }

    const codec = SubscriptionEndpointCodec();
    ServerData? nextPending;
    if (!matchesPending) {
      final server = await AppDatabaseServerQueries.loadServer(database: database, row: row);
      final current = server.serverData.subscriptionEndpoint;
      // A newer fetch may have returned the old primary endpoint and cleared pending.
      // Keep that endpoint available if native VPN has now connected to another version.
      nextPending = pending ?? (current == endpoint ? null : current);
    }

    await update.write(AppDatabaseServerQueries.endpointValues(endpoint));
    await AppDatabaseServerQueries.writeCertificate(
      database: database,
      serverId: parsedId,
      certificate: endpoint.certificate,
    );
    await update.write(
      db.ServersCompanion(
        pendingSubscriptionEndpoint: Value(nextPending == null ? null : codec.encode(nextPending)),
        pendingSubscriptionApplyFailed: Value(
          nextPending != null && pending == nextPending && row.pendingSubscriptionApplyFailed,
        ),
      ),
    );

    return true;
  });

  Future<T> _runSubscriptionTransaction<T>(Future<T> Function() operation) async {
    try {
      return await database.transaction(operation);
    } on SqliteException catch (_, stackTrace) {
      Error.throwWithStackTrace(const SubscriptionStorageException(), stackTrace);
    } on FormatException catch (_, stackTrace) {
      Error.throwWithStackTrace(const SubscriptionRefreshException(), stackTrace);
    }
  }

  Future<SubscriptionSnapshot?> _loadSubscriptionSnapshot(String id) async {
    final row = await _loadServerRowById(int.parse(id));
    if (row == null || row.subscriptionUrl == null) {
      return null;
    }
    final server = await AppDatabaseServerQueries.loadServer(database: database, row: row);

    return _buildSubscriptionSnapshot(row, server);
  }

  ServerData? _decodePendingEndpoint(String? value) =>
      value == null ? null : const SubscriptionEndpointCodec().decode(value).subscriptionEndpoint;

  SubscriptionSnapshot _buildSubscriptionSnapshot(db.Server row, Server server) {
    final interval = SubscriptionRefreshInterval.values
        .where((value) => value.preferenceValue == row.subscriptionFailureInterval)
        .firstOrNull;
    final error = SubscriptionErrorCode.values.where((value) => value.sdkCode == row.subscriptionLastError).firstOrNull;

    return SubscriptionSnapshot(
      server: server,
      pendingEndpoint: _decodePendingEndpoint(row.pendingSubscriptionEndpoint),
      pendingEndpointApplyFailed: row.pendingSubscriptionApplyFailed,
      schedule: SubscriptionRefreshSchedule(
        failureInterval: interval,
        cycleStartedAt: row.subscriptionCycleStartedAt?.toUtc(),
        lastAttemptAt: row.subscriptionLastAttemptAt?.toUtc(),
        failureCount: row.subscriptionFailureCount,
        lastError: error,
      ),
    );
  }

  Future<db.Server?> _loadServerRowById(int id) =>
      (database.select(database.servers)..where((row) => row.id.equals(id))).getSingleOrNull();
}
