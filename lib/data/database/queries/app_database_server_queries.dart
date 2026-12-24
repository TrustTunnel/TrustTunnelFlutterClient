import 'package:drift/drift.dart';
import 'package:trusttunnel/common/utils/certificate_encoders.dart';
import 'package:trusttunnel/data/database/app_database.dart' as db;
import 'package:trusttunnel/data/model/certificate.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/tls_fingerprint.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';

/// Shared server queries that run in the caller's Drift transaction.
abstract final class AppDatabaseServerQueries {
  /// Loads related records in batches and preserves the input row order.
  static Future<List<Server>> loadServers({
    required db.AppDatabase database,
    required List<db.Server> rows,
  }) async {
    if (rows.isEmpty) {
      return [];
    }

    final certs = await database.select(database.certificateTable).get();

    final certsMap = {for (final c in certs) c.serverId: c};

    final dnsRows = await _loadDnsAddresses(database, {for (final row in rows) row.id});

    final dnsByServer = <int, List<String>>{};
    for (final d in dnsRows) {
      (dnsByServer[d.serverId] ??= <String>[]).add(d.data);
    }

    return rows.map(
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
  }

  /// Attaches DNS addresses and the optional certificate to one row.
  static Future<Server> loadServer({
    required db.AppDatabase database,
    required db.Server row,
  }) async {
    final dnsServers = await _loadDnsAddresses(database, {row.id});

    final cert = await (database.select(
      database.certificateTable,
    )..where((e) => e.serverId.equals(row.id))).getSingleOrNull();

    return _mapServer(
      row,
      dnsServers: dnsServers.map((e) => e.data).toList(),
      certificate: cert == null ? null : _parseCert(cert),
    );
  }

  /// Excludes the name, routing, DNS, selection and subscription metadata.
  static db.ServersCompanion endpointValues(ServerData data) => db.ServersCompanion(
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

  /// Replaces the certificate or removes it when [certificate] is null.
  static Future<void> writeCertificate({
    required db.AppDatabase database,
    required int serverId,
    required Certificate? certificate,
  }) async {
    if (certificate == null) {
      await database.certificateTable.deleteWhere((row) => row.serverId.equals(serverId));
    } else {
      await database.certificateTable.insertOnConflictUpdate(
        CertificateEncoder(serverId: serverId).convert(certificate),
      );
    }
  }

  static Server _mapServer(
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
  static Future<List<db.DnsServer>> _loadDnsAddresses(db.AppDatabase database, Set<int> serverIds) async {
    final query = database.select(database.dnsServers)
      ..where((r) => r.serverId.isIn(serverIds))
      ..orderBy(
        [
          (r) => OrderingTerm.asc(
            r.rowId,
          ),
        ],
      );

    return query.get();
  }

  static Certificate _parseCert(db.CertificateTableData input) => const CertificateDecoder().convert(input);
}
