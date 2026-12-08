import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/server_data.dart';

/// {@template server_data_source}
/// Persistence interface for VPN servers and their related settings.
///
/// A server record typically includes:
/// - connection endpoint data (IP, domain),
/// - credentials,
/// - a selected VPN protocol,
/// - DNS resolver list,
/// - and a reference to a routing profile.
/// {@endtemplate}
abstract class ServerDataSource {
  /// {@template server_data_source_add_new_server}
  /// Stores a server and its DNS server list.
  ///
  /// Returns the server with its new ID and [ServerData.selected] set to false.
  /// {@endtemplate}
  Future<Server> addNewServer({required ServerData request});

  /// {@template server_data_source_get_server_by_id}
  /// Loads a server by ID. Returns null if it was removed or does not exist.
  /// {@endtemplate}
  Future<Server?> getServerById({required String id});

  /// Stores the refresh time and any changed endpoint fields in one transaction.
  ///
  /// Returns false if the server is gone or its subscription URL has changed.
  Future<bool> updateSubscription({
    required String id,
    required ServerData request,
    required bool endpointChanged,
  });

  /// {@template server_data_source_get_all_servers}
  /// Loads all servers in ascending identifier order.
  ///
  /// Returns an empty list if no servers exist.
  /// {@endtemplate}
  Future<List<Server>> getAllServers();

  /// {@template server_data_source_set_selected_server_id}
  /// Marks the server with [id] as selected and unselects any previously selected one.
  ///
  /// Implementations should ensure that at most one server is selected at a time.
  /// {@endtemplate}
  Future<void> setSelectedServerId({required String? id});

  /// {@template server_data_source_remove_server}
  /// Removes a server record by its identifier.
  /// {@endtemplate}
  Future<void> removeServer({required String serverId});

  /// {@template server_data_source_set_new_server}
  /// Saves edits to an existing server.
  ///
  /// For subscription servers, saves only the name, DNS, and routing profile.
  /// {@endtemplate}
  Future<void> setNewServer({required String id, required ServerData request});
}
