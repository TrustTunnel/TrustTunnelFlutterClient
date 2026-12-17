import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/constants/app_constants.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_name_utils.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/data/repository/deep_link_repository.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_exception.dart';

/// Imports server links and saves servers added through a subscription.
final class ServerSubscriptionLinkController extends BaseStateController<ServerSubscriptionLinkState>
    with SequentialControllerHandler {
  final DeepLinkRepository _deepLinkRepository;
  final VoidCallback _onServersChanged;
  final ServerRepository _serverRepository;
  final SubscriptionRepository _subscriptionRepository;
  final String Function(String, int) _numberedServerName;
  final ValueChanged<ServerData> _onConfigurationImported;
  final ValueChanged<String> _onSubscriptionAdded;

  /// Calls [onServersChanged] after insertion even if the form has closed.
  ServerSubscriptionLinkController({
    required this._onServersChanged,
    required this._deepLinkRepository,
    required this._serverRepository,
    required this._subscriptionRepository,
    required this._numberedServerName,
    required this._onConfigurationImported,
    required this._onSubscriptionAdded,
    ServerData? initialSubscriptionData,
  }) : super(initialState: ServerSubscriptionLinkState.idle(initialSubscriptionData: initialSubscriptionData));

  /// Uses the subscription link that opened this form, if present.
  void openInitialSubscription() => handle(() {
    final data = state.initialSubscriptionData;
    if (!state.loading && data != null) {
      _requestCredentialsOrAddSubscription(data);
    }
  });

  /// Processes a pasted link or retries the original system link.
  void submitLink(String input) => handle(() {
    if (state.loading || state.credentialsServerData != null) {
      return;
    }
    final initialSubscriptionData = state.initialSubscriptionData;
    if (initialSubscriptionData != null) {
      _requestCredentialsOrAddSubscription(initialSubscriptionData);

      return;
    }

    const scheme = AppConstants.deepLinkScheme;
    final uri = Uri.tryParse(input);
    final isTrustTunnelLink = uri?.scheme == scheme && input.startsWith('://', scheme.length);
    if (isTrustTunnelLink) {
      setState(
        ServerSubscriptionLinkState.loading(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: state.credentialsServerData,
        ),
      );

      // The encoded configuration is case-sensitive. Normalize only the scheme.
      final deepLink = '$scheme${input.substring(scheme.length)}';
      unawaited(_decodeLink(deepLink));

      return;
    }

    final subscriptionUrl = SubscriptionUrl.tryParse(input);
    if (subscriptionUrl == null) {
      setState(
        ServerSubscriptionLinkState.error(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: state.credentialsServerData,
          error: const InvalidServerLinkException(),
        ),
      );

      return;
    }
    _requestCredentialsOrAddSubscription(ServerData.empty(subscriptionUrl: subscriptionUrl));
  });

  /// Adds the subscription with the credentials from the form.
  ///
  /// Two empty fields send the URL without extra credentials.
  void submitCredentials({required String username, required String password}) => handle(() {
    if (state.loading) {
      return;
    }
    final serverData = state.credentialsServerData;
    final subscriptionUrl = serverData?.subscriptionUrl;
    if (serverData == null || subscriptionUrl == null) {
      return;
    }

    final authenticatedUrl = subscriptionUrl.withCredentials(username, password);
    _startSubscriptionImport(serverData.copyWith(subscriptionUrl: ValueData(authenticatedUrl)));
  });

  /// Clears form feedback and discards any original link data.
  void linkChanged() => handle(() {
    if (!state.loading) {
      setState(const ServerSubscriptionLinkState.idle());
    }
  });

  /// Clears feedback for the credential fields.
  void credentialsChanged() => handle(() {
    if (state.error != null) {
      setState(
        ServerSubscriptionLinkState.idle(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: state.credentialsServerData,
        ),
      );
    }
  });

  /// Returns to the link field.
  void returnToLink() => handle(() {
    if (!state.loading) {
      setState(ServerSubscriptionLinkState.idle(initialSubscriptionData: state.initialSubscriptionData));
    }
  });

  Future<void> _decodeLink(String link) async {
    try {
      final serverData = await _deepLinkRepository.parseDataFromLink(deepLink: link);
      await handle(
        () {
          if (serverData.subscriptionUrl == null) {
            _onConfigurationImported(serverData);
            _onCompleted();
          } else {
            _requestCredentialsOrAddSubscription(serverData);
          }
        },
        errorHandler: _onError,
      );
    } on Object catch (error, stackTrace) {
      _reportImportFailure(error, stackTrace);
    }
  }

  void _requestCredentialsOrAddSubscription(ServerData serverData) {
    final subscriptionUrl = serverData.subscriptionUrl;
    if (subscriptionUrl != null && subscriptionUrl.requestUri.userInfo.isEmpty) {
      setState(
        ServerSubscriptionLinkState.idle(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: serverData,
        ),
      );

      return;
    }

    _startSubscriptionImport(serverData);
  }

  void _startSubscriptionImport(ServerData serverData) {
    setState(
      ServerSubscriptionLinkState.loading(
        initialSubscriptionData: state.initialSubscriptionData,
        credentialsServerData: state.credentialsServerData,
      ),
    );

    unawaited(_fetchSubscriptionAndSaveServer(serverData));
  }

  Future<void> _fetchSubscriptionAndSaveServer(ServerData serverData) async {
    try {
      final refreshedData = await _subscriptionRepository.refresh(serverData);
      if (isDisposed) {
        return;
      }
      final existingServers = await _serverRepository.getAllServers();
      if (isDisposed) {
        return;
      }

      final serverName = ServerNameUtils.findAvailable(
        baseName: refreshedData.name,
        otherNames: existingServers.map((server) => server.serverData.name),
        numberedName: _numberedServerName,
      );
      final server = await _serverRepository.addNewServer(request: refreshedData.copyWith(name: serverName));
      _onServersChanged();
      await handle(
        () => _onSubscriptionAdded(server.serverData.name),
        errorHandler: _onError,
        completionHandler: _onCompleted,
      );
    } on Object catch (error, stackTrace) {
      _reportImportFailure(error, stackTrace);
    }
  }

  void _reportImportFailure(Object error, StackTrace stackTrace) {
    unawaited(
      handle(() {
        final failure = ServerLinkImportException(cause: error is SubscriptionException ? error : null);
        super.onError(failure, stackTrace);
        _onError(error, stackTrace);
      }),
    );
  }

  void _onError(Object error, StackTrace _) => setState(
    ServerSubscriptionLinkState.error(
      initialSubscriptionData: state.initialSubscriptionData,
      credentialsServerData: state.credentialsServerData,
      error: ServerLinkImportException(cause: error is SubscriptionException ? error : null),
    ),
  );

  void _onCompleted() {
    if (state.loading) {
      setState(
        ServerSubscriptionLinkState.idle(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: state.credentialsServerData,
        ),
      );
    }
  }
}
