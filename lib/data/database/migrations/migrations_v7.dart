import 'package:drift/drift.dart';
import 'package:trusttunnel/data/database/app_database.dart';
import 'package:trusttunnel/data/database/migrations/migrations.dart';

/// Adds subscription metadata and endpoint flags to saved servers.
class MigrationsV7 implements Migrations {
  const MigrationsV7();

  @override
  Future<void> migrate(GeneratedDatabase database, Migrator m) async {
    final servers = (database as AppDatabase).servers;
    await m.addColumn(servers, servers.subscriptionUrl);
    await m.addColumn(servers, servers.subscriptionLastFetchedAt);
    await m.addColumn(servers, servers.skipVerification);
    await m.addColumn(servers, servers.antiDpi);
  }
}
