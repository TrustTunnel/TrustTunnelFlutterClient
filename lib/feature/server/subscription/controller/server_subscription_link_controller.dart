import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/constants/app_constants.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_name_utils.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/data/repository/deep_link_repository.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_state.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_error.dart';

/// Imports server links and saves servers added through a subscription.
final class ServerSubscriptionLinkController extends BaseStateController<ServerSubscriptionLinkState>
    with SequentialControllerHandler {
  final DeepLinkRepository _deepLinkRepository;
  final ServerRepository _serverRepository;
  final SubscriptionRepository _subscriptionRepository;
  final String Function(String, int) _numberedServerName;
  final ValueChanged<ServerData> _onConfigurationImported;
  final ValueChanged<String> _onSubscriptionAdded;

  ServerSubscriptionLinkController({
    required this._deepLinkRepository,
    required this._serverRepository,
    required this._subscriptionRepository,
    required this._numberedServerName,
    required this._onConfigurationImported,
    required this._onSubscriptionAdded,
    ServerData? initialSubscriptionData,
  }) : super(initialState: ServerSubscriptionLinkState.idle(initialSubscriptionData: initialSubscriptionData));

  /// Uses the subscription link that opened this form, if present.
  void openInitialSubscription() => handle(
    () async {
      final initialSubscriptionData = state.initialSubscriptionData;
      if (initialSubscriptionData != null) {
        await _openSubscription(initialSubscriptionData);
      }
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  /// Processes a pasted link or retries the original system link.
  void submitLink(String input) {
    // Check the operation state before queuing a submission so it cannot run as a retry.
    if (state.loading) {
      return;
    }

    handle(
      () async {
        if (state.credentialsServerData != null) {
          return;
        }

        final initialSubscriptionData = state.initialSubscriptionData;
        if (initialSubscriptionData != null) {
          await _openSubscription(initialSubscriptionData);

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
          final serverData = await _deepLinkRepository.parseDataFromLink(deepLink: deepLink);
          if (isDisposed) {
            return;
          }

          if (serverData.subscriptionUrl == null) {
            _onConfigurationImported(serverData);
          } else {
            await _openSubscription(serverData);
          }

          return;
        }

        final subscriptionUrl = SubscriptionUrl.tryParse(input);
        if (subscriptionUrl == null) {
          setState(
            ServerSubscriptionLinkState.error(
              initialSubscriptionData: state.initialSubscriptionData,
              credentialsServerData: state.credentialsServerData,
              error: ServerSubscriptionLinkError.invalidLink,
            ),
          );
        } else {
          await _openSubscription(ServerData.empty(subscriptionUrl: subscriptionUrl));
        }
      },
      errorHandler: _onError,
      completionHandler: _onCompleted,
    );
  }

  /// Adds the subscription with the credentials from the form.
  ///
  /// Two empty fields send the URL without extra credentials.
  void submitCredentials({required String username, required String password}) {
    if (state.loading) {
      return;
    }

    handle(
      () async {
        final serverData = state.credentialsServerData;
        final subscriptionUrl = serverData?.subscriptionUrl;
        if (serverData == null || subscriptionUrl == null) {
          return;
        }

        final authenticatedUrl = subscriptionUrl.withCredentials(username, password);
        await _addSubscription(serverData.copyWith(subscriptionUrl: ValueData(authenticatedUrl)));
      },
      errorHandler: _onError,
      completionHandler: _onCompleted,
    );
  }

  /// Clears form feedback and discards any original link data.
  void linkChanged() => handle(() => setState(const ServerSubscriptionLinkState.idle()));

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
  void returnToLink() =>
      handle(() => setState(ServerSubscriptionLinkState.idle(initialSubscriptionData: state.initialSubscriptionData)));

  Future<void> _openSubscription(ServerData serverData) async {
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

    await _addSubscription(serverData);
  }

  Future<void> _addSubscription(ServerData serverData) async {
    setState(
      ServerSubscriptionLinkState.loading(
        initialSubscriptionData: state.initialSubscriptionData,
        credentialsServerData: state.credentialsServerData,
      ),
    );

    final refreshedData = await _subscriptionRepository.refresh(serverData);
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
    if (!isDisposed) {
      _onSubscriptionAdded(server.serverData.name);
    }
  }

  void _onError(Object _, StackTrace _) => setState(
    ServerSubscriptionLinkState.error(
      initialSubscriptionData: state.initialSubscriptionData,
      credentialsServerData: state.credentialsServerData,
      error: ServerSubscriptionLinkError.importFailed,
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
