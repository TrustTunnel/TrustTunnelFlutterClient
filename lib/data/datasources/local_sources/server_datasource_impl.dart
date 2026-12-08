import 'package:drift/drift.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/certificate_encoders.dart';
import 'package:trusttunnel/data/database/app_database.dart' as db;
import 'package:trusttunnel/data/datasources/server_datasource.dart';
import 'package:trusttunnel/data/model/certificate.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/tls_fingerprint.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';

/// {@template server_data_source_impl}
/// Drift-backed implementation of [ServerDataSource].
///
/// Server records are stored in the `servers` table, while DNS server entries
/// are stored in `dnsServers` and linked by `serverId`.
///
/// Persist each new server, its DNS entries and certificate in one transaction.
/// {@endtemplate}
class ServerDataSourceImpl implements ServerDataSource {
  /// Drift database used for persistence.
  final db.AppDatabase database;

  /// {@macro server_data_source_impl}
  ServerDataSourceImpl({required this.database});

  /// {@macro server_data_source_add_new_server}
  @override
  Future<Server> addNewServer({required ServerData request}) => database.transaction(() async {
    final subscriptionLastFetchedAt = request.subscriptionLastFetchedAt?.toUtc();
    final serverId = await database.servers.insertOnConflictUpdate(
      db.ServersCompanion.insert(
        ipAddress: request.ipAddress,
        selected: const Value(false),
        name: request.name,
        domain: request.domain,
        login: request.username,
        password: request.password,
        vpnProtocolId: request.vpnProtocol.value,
        tlsFingerprint: Value(request.tlsFingerprint.value),
        ipv6Enabled: Value(request.ipv6),
        tlsPrefix: Value(request.tlsPrefix),
        tlsAuthenticationType: Value(request.tlsAuthenticationType.value),
        clientRandomAuthKey: Value(request.clientRandomAuthKey),
        routingProfileId: int.parse(
          request.routingProfileId,
        ),
        customSni: Value(request.customSni),
        subscriptionUrl: Value(request.subscriptionUrl),
        subscriptionLastFetchedAt: Value(subscriptionLastFetchedAt),
        skipVerification: Value(request.skipVerification),
        antiDpi: Value(request.antiDpi),
      ),
    );

    await database.dnsServers.insertAll(
      request.dnsServers.map(
        (s) => db.DnsServersCompanion.insert(
          serverId: serverId,
          data: s,
        ),
      ),
    );

    if (request.certificate != null) {
      await database.certificateTable.insertOnConflictUpdate(
        CertificateEncoder(serverId: serverId).convert(request.certificate!),
      );
    }

    return Server(
      id: serverId.toString(),
      serverData: request.copyWith(
        selected: false,
        subscriptionLastFetchedAt: ValueData(subscriptionLastFetchedAt),
      ),
    );
  });

  /// {@macro server_data_source_get_all_servers}
  ///
  /// This method loads server rows first, then loads DNS rows for all servers,
  /// and finally assembles [Server] instances.
  @override
  Future<List<Server>> getAllServers() => database.transaction(() async {
    final serversRows = await (database.select(
      database.servers,
    )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
    if (serversRows.isEmpty) {
      return [];
    }

    final certs = await database.select(database.certificateTable).get();

    final certsMap = {for (final c in certs) c.serverId: c};

    final serverIds = serversRows.map((s) => s.id).toList();

    final dnsRows = await _loadDnsAddresses({
      ...serverIds.map(
        (e) => e.toString(),
      ),
    });

    final dnsByServer = <int, List<String>>{};
    for (final d in dnsRows) {
      (dnsByServer[d.serverId] ??= <String>[]).add(d.data);
    }

    return serversRows.map(
      (e) {
        final rawCert = certsMap[e.id];
        final cert = rawCert == null ? null : _parseCert(rawCert);

        return _mapServer(
          e,
          dnsServers: dnsByServer[e.id] ?? const [],
          certificate: cert,
        );
      },
    ).toList();
  });

  /// {@macro server_data_source_set_selected_server_id}
  @override
  Future<void> setSelectedServerId({required String? id}) => database.transaction(() async {
    final parsedId = id == null ? null : int.parse(id);
    if (parsedId != null) {
      final server = await (database.select(database.servers)..where((e) => e.id.equals(parsedId))).getSingleOrNull();
      if (server == null) {
        throw StateError('Server not found');
      }
    }

    final updatePrevious = database.servers.update()..where((e) => e.selected.equals(true));
    await updatePrevious.write(const db.ServersCompanion(selected: Value(false)));

    if (parsedId != null) {
      final updateCurrent = database.servers.update()..where((e) => e.id.equals(parsedId));
      await updateCurrent.write(const db.ServersCompanion(selected: Value(true)));
    }
  });

  /// {@macro server_data_source_remove_server}
  @override
  Future<void> removeServer({required String serverId}) => database.servers.deleteWhere(
    (e) => e.id.equals(
      int.parse(serverId),
    ),
  );

  /// {@macro server_data_source_set_new_server}
  ///
  /// DNS entries are fully replaced: existing rows are deleted and then the new
  /// list is inserted.
  @override
  Future<void> setNewServer({required String id, required ServerData request}) => database.transaction(() async {
    final parsedId = int.parse(id);
    final table = database.servers;
    final server = await (database.select(table)..where((row) => row.id.equals(parsedId))).getSingleOrNull();
    if (server == null) {
      throw StateError('Server not found');
    }

    final update = table.update()..where((row) => row.id.equals(parsedId));
    await update.write(
      db.ServersCompanion(
        name: Value(request.name),
        routingProfileId: Value(int.parse(request.routingProfileId)),
      ),
    );

    await database.dnsServers.deleteWhere((e) => e.serverId.equals(parsedId));
    await database.dnsServers.insertAll(
      request.dnsServers.map(
        (address) => db.DnsServersCompanion.insert(serverId: parsedId, data: address),
      ),
    );

    if (server.subscriptionUrl == null) {
      await update.write(_endpointValues(request));
      await _writeCertificate(parsedId, request.certificate);
    }
  });

  @override
  Future<bool> updateSubscription({
    required String id,
    required ServerData request,
    required bool endpointChanged,
  }) => database.transaction(() async {
    final parsedId = int.parse(id);
    final table = database.servers;
    final current = await (database.select(table)..where((row) => row.id.equals(parsedId))).getSingleOrNull();
    if (current == null || current.subscriptionUrl == null || current.subscriptionUrl != request.subscriptionUrl) {
      return false;
    }

    final update = table.update()..where((row) => row.id.equals(parsedId));
    if (endpointChanged) {
      await update.write(_endpointValues(request));
      await _writeCertificate(parsedId, request.certificate);
    }
    await update.write(
      db.ServersCompanion(subscriptionLastFetchedAt: Value(request.subscriptionLastFetchedAt?.toUtc())),
    );

    return true;
  });

  /// {@macro server_data_source_get_server_by_id}
  @override
  Future<Server?> getServerById({required String id}) => database.transaction(() async {
    final parsedId = int.parse(id);

    final server = await (database.select(
      database.servers,
    )..where((e) => e.id.equals(parsedId))).getSingleOrNull();

    if (server == null) {
      return null;
    }

    final dnsServers = await _loadDnsAddresses({id});

    final cert = await (database.select(
      database.certificateTable,
    )..where((e) => e.serverId.equals(parsedId))).getSingleOrNull();

    return _mapServer(
      server,
      dnsServers: dnsServers.map((e) => e.data).toList(),
      certificate: cert == null ? null : _parseCert(cert),
    );
  });

  db.ServersCompanion _endpointValues(ServerData data) => db.ServersCompanion(
    ipAddress: Value(data.ipAddress),
    domain: Value(data.domain),
    login: Value(data.username),
    password: Value(data.password),
    vpnProtocolId: Value(data.vpnProtocol.value),
    tlsFingerprint: Value(data.tlsFingerprint.value),
    ipv6Enabled: Value(data.ipv6),
    tlsPrefix: Value(data.tlsPrefix),
    tlsAuthenticationType: Value(data.tlsAuthenticationType.value),
    clientRandomAuthKey: Value(data.clientRandomAuthKey),
    customSni: Value(data.customSni),
    skipVerification: Value(data.skipVerification),
    antiDpi: Value(data.antiDpi),
  );

  Future<void> _writeCertificate(int serverId, Certificate? certificate) async {
    if (certificate == null) {
      await database.certificateTable.deleteWhere((row) => row.serverId.equals(serverId));
    } else {
      await database.certificateTable.insertOnConflictUpdate(
        CertificateEncoder(serverId: serverId).convert(certificate),
      );
    }
  }

  Server _mapServer(
    db.Server row, {
    required List<String> dnsServers,
    required Certificate? certificate,
  }) => Server(
    id: row.id.toString(),
    serverData: ServerData(
      name: row.name,
      ipAddress: row.ipAddress,
      domain: row.domain,
      username: row.login,
      password: row.password,
      vpnProtocol: VpnProtocol.values.firstWhere((p) => p.value == row.vpnProtocolId),
      tlsFingerprint: TlsFingerprint.values.firstWhere((f) => f.value == row.tlsFingerprint),
      dnsServers: dnsServers,
      routingProfileId: row.routingProfileId.toString(),
      selected: row.selected,
      ipv6: row.ipv6Enabled,
      tlsPrefix: row.tlsPrefix,
      tlsAuthenticationType: TlsAuthenticationType.values.firstWhere((t) => t.value == row.tlsAuthenticationType),
      clientRandomAuthKey: row.clientRandomAuthKey,
      certificate: certificate,
      customSni: row.customSni,
      subscriptionUrl: row.subscriptionUrl,
      subscriptionLastFetchedAt: row.subscriptionLastFetchedAt?.toUtc(),
      skipVerification: row.skipVerification,
      antiDpi: row.antiDpi,
    ),
  );

  /// Loads DNS server rows for the given server ids.
  ///
  /// Rows are returned in insertion order (ascending by row id).
  Future<List<db.DnsServer>> _loadDnsAddresses(Set<String> serversIds) async {
    final parsedIds = serversIds.map(int.parse).toSet();

    final select = database.select(database.dnsServers)
      ..where((r) => r.serverId.isIn(parsedIds))
      ..orderBy(
        [
          (r) => OrderingTerm.asc(
            r.rowId,
          ),
        ],
      );

    return select.get();
  }

  Certificate _parseCert(db.CertificateTableData input) => const CertificateDecoder().convert(input);
}
