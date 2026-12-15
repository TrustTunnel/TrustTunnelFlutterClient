import 'dart:async';

import 'package:trusttunnel/data/datasources/certificate_datasource.dart';
import 'package:trusttunnel/data/datasources/server_datasource.dart';
import 'package:trusttunnel/data/model/certificate.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';

abstract class ServerRepository {
  /// Creates a server and returns it with its new ID and [ServerData.selected] set to false.
  ///
  /// Throws [SubscriptionServerSaveException] if saving a subscription server fails.
  Future<Server> addNewServer({required ServerData request});

  Future<List<Server>> getAllServers();

  Future<Server?> getServerById({required String id});

  Future<void> setSelectedServerId({required String? id});

  Future<void> setNewServer({required String id, required ServerData request});

  /// Stores the refresh time and, when [endpointChanged] is true, the new endpoint.
  ///
  /// Returns false if the server was removed or its subscription URL changed.
  Future<bool> updateSubscription({
    required String id,
    required ServerData request,
    required bool endpointChanged,
  });

  Future<Certificate?> pickCertificate();

  Future<void> removeServer({required String serverId});
}

class ServerRepositoryImpl implements ServerRepository {
  final ServerDataSource _serverDataSource;
  final CertificateDataSource _certificateDataSource;

  ServerRepositoryImpl({
    required this._serverDataSource,
    required this._certificateDataSource,
  });

  @override
  Future<Server> addNewServer({required ServerData request}) async {
    try {
      return await _serverDataSource.addNewServer(request: request);
    } on Exception catch (_, stackTrace) {
      if (request.subscriptionUrl == null) {
        rethrow;
      }

      // A failed insert can include its bound parameters in the database error.
      Error.throwWithStackTrace(const SubscriptionServerSaveException(), stackTrace);
    }
  }

  @override
  Future<List<Server>> getAllServers() async {
    final servers = await _serverDataSource.getAllServers();

    return servers;
  }

  @override
  Future<void> setNewServer({required String id, required ServerData request}) =>
      _serverDataSource.setNewServer(id: id, request: request);

  @override
  Future<void> setSelectedServerId({required String? id}) => _serverDataSource.setSelectedServerId(id: id);

  @override
  Future<void> removeServer({required String serverId}) => _serverDataSource.removeServer(serverId: serverId);

  @override
  Future<Server?> getServerById({required String id}) => _serverDataSource.getServerById(id: id);

  @override
  Future<bool> updateSubscription({
    required String id,
    required ServerData request,
    required bool endpointChanged,
  }) => _serverDataSource.updateSubscription(
    id: id,
    request: request,
    endpointChanged: endpointChanged,
  );

  @override
  Future<Certificate?> pickCertificate() => _certificateDataSource.pickCertificate();
}
