import 'package:adguard_logger/adguard_logger.dart';
import 'package:drift/drift.dart';
import 'package:trusttunnel/common/utils/routing_profile_utils.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v2.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v3.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v4.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v5.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v6.dart';
import 'package:trusttunnel/data/database/migrations/migrations_v7.dart';
import 'package:trusttunnel/data/database/subscription_url_converter.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/feature/routing/routing_details/model/routing_profile_name.dart';

import 'connection.dart' as impl;

part 'app_database.g.dart';

@DriftDatabase(
  include: {'tables/index.drift'},
)
class AppDatabase extends _$AppDatabase {
  static const _defaultExcludedRoutes = [
    '10.0.0.0/8',
    '100.64.0.0/10',
    '169.254.0.0/16',
    '172.16.0.0/12',
    '192.0.0.0/24',
    '192.168.0.0/16',
    '255.255.255.255/32',
  ];

  AppDatabase() : super(impl.connect());

  AppDatabase.inMemory(super.e);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await _runMigrationStep('create_all', () => m.createAll());
      if (await routingModes.count().getSingle() == 0) {
        await into(routingModes).insert(
          RoutingModesCompanion.insert(
            id: const Value(1),
          ),
        );

        await into(routingModes).insert(
          RoutingModesCompanion.insert(
            id: const Value(2),
          ),
        );
      }

      if (await protocols.count().getSingle() == 0) {
        await into(protocols).insert(
          ProtocolsCompanion.insert(
            id: const Value(1),
          ),
        );
        await into(protocols).insert(
          ProtocolsCompanion.insert(
            id: const Value(2),
          ),
        );
      }

      if (await vpnRequests.count().getSingle() == 0) {
        await into(vpnRequests).insert(
          VpnRequestsCompanion.insert(
            decision: 1,
            destinationIpAddress: '192.168.0.1',
            protocolName: 'UDP',
            sourceIpAddress: '192.168.0.1',
            zonedDateTime: DateTime.now().add(const Duration(seconds: 1)).toIso8601String(),
          ),
        );
        await into(vpnRequests).insert(
          VpnRequestsCompanion.insert(
            decision: 2,
            destinationIpAddress: '192.168.0.2',
            protocolName: 'UDP',
            sourceIpAddress: '192.168.0.1',
            zonedDateTime: DateTime.now().add(const Duration(seconds: 2)).toIso8601String(),
          ),
        );
        await into(vpnRequests).insert(
          VpnRequestsCompanion.insert(
            decision: 1,
            destinationIpAddress: '192.168.0.3',
            protocolName: 'TCP',
            sourceIpAddress: '192.168.0.1',
            zonedDateTime: DateTime.now().add(const Duration(seconds: 3)).toIso8601String(),
          ),
        );
        await into(vpnRequests).insert(
          VpnRequestsCompanion.insert(
            decision: 2,
            destinationIpAddress: '192.168.0.1',
            protocolName: 'TCP',
            sourceIpAddress: '192.168.0.4',
            zonedDateTime: DateTime.now().add(const Duration(seconds: 4)).toIso8601String(),
          ),
        );
      }

      if (await routingProfiles.count().getSingle() == 0) {
        await into(routingProfiles).insert(
          RoutingProfilesCompanion.insert(
            name: const RoutingProfileName.defaultProfile().value,
            defaultMode: 2,
            id: Value(
              int.parse(
                RoutingProfileUtils.defaultRoutingProfileId,
              ),
            ),
          ),
        );

        await excludedRoutes.insertAll(
          _defaultExcludedRoutes.map(
            (e) => ExcludedRoutesCompanion.insert(
              value: e,
            ),
          ),
        );
      }
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await _runMigrationStep('v2', () => const MigrationsV2().migrate(this, m));
      }
      if (from < 3) {
        await _runMigrationStep('v3', () => const MigrationsV3().migrate(this, m));
      }
      if (from < 4) {
        await _runMigrationStep('v4', () => const MigrationsV4().migrate(this, m));
      }
      if (from < 5) {
        await _runMigrationStep('v5', () => const MigrationsV5().migrate(this, m));
      }
      if (from < 6) {
        await _runMigrationStep('v6', () => const MigrationsV6().migrate(this, m));
      }
      if (from < 7) {
        await _runMigrationStep('v7', () => transaction(() => const MigrationsV7().migrate(this, m)));
      }
    },
  );

  Future<void> _runMigrationStep(String name, Future<void> Function() action) async {
    await action();
    logger.logInfo(
      'DB migration completed: $name',
      additionalTags: const ['database', 'migration'],
    );
  }
}
