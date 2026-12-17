import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';
import 'package:trusttunnel/data/model/server.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';

abstract class ServersScopeController implements Listenable {
  abstract final List<Server> servers;
  abstract final Server? selectedServer;
  abstract final PresentationException? error;
  abstract final bool loading;

  abstract final void Function({
    required String serverId,
    required String Function(String name, int number) numberedName,
    ValueChanged<Server>? onDuplicated,
    VoidCallback? onError,
  })
  duplicateServer;

  abstract final void Function({
    VoidCallback? onLoaded,
    VoidCallback? onError,
  })
  fetchServers;

  /// Reloads saved subscription changes, sharing the next read with other waiting callers.
  abstract final void Function({
    required VoidCallback onLoaded,
    required VoidCallback onError,
  })
  reloadServersAfterSubscriptionUpdate;

  /// Saves selection only; callers cancel obsolete VPN preparation before changing it.
  /// [onSelected] runs after both the selection and launch target have been saved.
  /// [onError] completes the caller's pending work; the error is also published by this scope.
  void selectServer(
    String? serverId, {
    VoidCallback? onSelected,
    VoidCallback? onError,
  });
}

/// Waits for the server list before a connection uses the saved endpoint.
extension SubscriptionServerList on ServersScopeController {
  /// Throws [SubscriptionPublicationException] if the updated list could not be loaded.
  Future<void> waitForServerReloadAfterSubscriptionUpdate() {
    final loaded = Completer<void>();
    reloadServersAfterSubscriptionUpdate(
      onLoaded: loaded.complete,
      onError: () => loaded.completeError(const SubscriptionPublicationException()),
    );

    return loaded.future;
  }
}
