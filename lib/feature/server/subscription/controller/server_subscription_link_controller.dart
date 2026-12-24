import 'package:flutter/foundation.dart';
import 'package:trusttunnel/common/constants/app_constants.dart';
import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/error/model/domain_exception.dart';
import 'package:trusttunnel/common/utils/server_name_utils.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/subscription_error_code.dart';
import 'package:trusttunnel/data/model/subscription_exception.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/data/repository/deep_link_repository.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/data/repository/subscription_repository.dart';
import 'package:trusttunnel/feature/server/subscription/controller/server_subscription_link_state.dart';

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

  /// Validates [link] and imports its configuration or adds the subscription server.
  ///
  /// [onError] receives a [DomainException] when the link cannot be imported.
  void submitLink({void Function(DomainException)? onError, required String link}) => handle(
    () async {
      setState(
        ServerSubscriptionLinkState.loading(
          initialSubscriptionData: state.initialSubscriptionData,
          credentialsServerData: state.credentialsServerData,
        ),
      );

      final parsedLink = Uri.tryParse(link);

      if (parsedLink?.scheme == AppConstants.deepLinkScheme) {
        await _decodeTrustTunnelLink(link);

        return;
      }

      if (parsedLink?.scheme == 'https') {
        await _decodeSubscriptionUrlLink(link);

        return;
      }

      throw const InvalidServerLinkException();
    },
    errorHandler: (error, stackTrace) {
      if (error is DomainException) {
        onError?.call(error);
      }
    },
    completionHandler: _onCompleted,
  );

  Future<void> _decodeTrustTunnelLink(String link) async {
    try {
      final serverData = await _deepLinkRepository.parseDataFromLink(deepLink: link);
      if (isDisposed) {
        return;
      }

      if (serverData.subscriptionUrl == null) {
        _onConfigurationImported(serverData);

        return;
      }

      await _addSubscriptionServer(serverData);
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(const ServerLinkAddFailedException(), stackTrace);
    }
  }

  Future<void> _decodeSubscriptionUrlLink(String link) async {
    final subscriptionUrl = SubscriptionUrl.tryParse(link);
    if (subscriptionUrl == null) {
      throw const UnreachableSubscriptionUrlException();
    }

    try {
      await _addSubscriptionServer(ServerData.empty(subscriptionUrl: subscriptionUrl));
    } on SubscriptionRefreshException catch (error, stackTrace) {
      final exception = switch (error.code) {
        SubscriptionErrorCode.invalidCredentials => const UnauthorizedSubscriptionUrlException(),
        SubscriptionErrorCode.networkError => const UnreachableSubscriptionUrlException(),
        _ => const ServerLinkAddFailedException(),
      };

      Error.throwWithStackTrace(exception, stackTrace);
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(const ServerLinkAddFailedException(), stackTrace);
    }
  }

  Future<void> _addSubscriptionServer(ServerData serverData) async {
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
    _onServersChanged();
    if (!isDisposed) {
      _onSubscriptionAdded(server.serverData.name);
    }
  }

  void _onCompleted() => setState(
    ServerSubscriptionLinkState.idle(
      initialSubscriptionData: state.initialSubscriptionData,
      credentialsServerData: state.credentialsServerData,
    ),
  );
}
