import 'package:trusttunnel/common/controller/concurrency/sequential_controller_handler.dart';
import 'package:trusttunnel/common/controller/controller/state_controller.dart';
import 'package:trusttunnel/common/error/exception_utils.dart';
import 'package:trusttunnel/common/error/model/enum/presentation_field_exception_code.dart';
import 'package:trusttunnel/common/error/model/presentation_code_exception.dart';
import 'package:trusttunnel/common/error/model/presentation_exception.dart';
import 'package:trusttunnel/common/error/model/presentation_field.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/server_name_utils.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/tls_fingerprint.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';
import 'package:trusttunnel/data/repository/routing_repository.dart';
import 'package:trusttunnel/data/repository/server_repository.dart';
import 'package:trusttunnel/feature/server/server_details/controller/servers_details_states.dart';
import 'package:trusttunnel/feature/server/server_details/domain/service/server_details_service.dart';

/// {@template products_controller}
/// Controller for managing products and purchase operations.
/// {@endtemplate}
final class ServerDetailsController extends BaseStateController<ServerDetailsState> with SequentialControllerHandler {
  final ServerRepository _repository;
  final RoutingRepository _routingRepository;
  final ServerDetailsService _detailsService;
  final String? _serverId;

  /// {@macro products_controller}
  ServerDetailsController({
    required this._repository,
    required this._routingRepository,
    required this._detailsService,
    required this._serverId,
    super.initialState = const ServerDetailsState.initial(),
  });

  /// Make a purchase for the given product ID
  void fetch({required String Function(String name, int number) numberedName}) {
    handle(
      () async {
        setState(
          ServerDetailsState.loading(
            data: state.data,
            initialData: state.initialData,
            fieldErrors: _getFieldErrorsWithTlsLengthCheck(state.data),
            routingProfiles: state.routingProfiles,
          ),
        );

        final profiles = await _routingRepository.getAllProfiles();
        if (_serverId == null) {
          String serverName = state.data.name.trim();

          if (serverName.isNotEmpty) {
            final servers = await _repository.getAllServers();
            serverName = ServerNameUtils.findAvailable(
              baseName: serverName,
              otherNames: servers.map((server) => server.serverData.name),
              numberedName: numberedName,
            );
          }

          setState(
            ServerDetailsState.idle(
              data: state.data.copyWith(
                name: serverName,
                dnsServers: _normalizeDnsServers(state.data.dnsServers),
              ),
              initialData: state.initialData,
              fieldErrors: state.fieldErrors,
              routingProfiles: profiles,
            ),
          );

          return;
        }

        final server = await _repository.getServerById(id: _serverId);

        if (server == null) {
          throw const PresentationNotFoundException();
        }

        final data = server.serverData.copyWith(
          dnsServers: _normalizeDnsServers(server.serverData.dnsServers),
        );

        setState(
          ServerDetailsState.idle(
            data: data,
            initialData: data,
            fieldErrors: _getFieldErrorsWithTlsLengthCheck(data),
            routingProfiles: profiles,
          ),
        );
      },
      errorHandler: _onError,
      completionHandler: _onCompleted,
    );
  }

  /// Merges refreshed endpoint data into the form and its saved baseline.
  ///
  /// Keeps the draft name, DNS settings, and routing profile.
  void subscriptionChanged(ServerData stored) => handle(() {
    final initialData = state.initialData;
    final previousRefreshTime = initialData.subscriptionLastFetchedAt;
    final storedRefreshTime = stored.subscriptionLastFetchedAt;
    final sameSubscription =
        initialData.subscriptionUrl != null && initialData.subscriptionUrl == stored.subscriptionUrl;
    if (!sameSubscription || storedRefreshTime == null) {
      return;
    }

    if (previousRefreshTime != null && storedRefreshTime.isBefore(previousRefreshTime)) {
      return;
    }

    final updatedBaseline = stored.copyWith(
      name: initialData.name,
      dnsServers: initialData.dnsServers,
      routingProfileId: initialData.routingProfileId,
      selected: initialData.selected,
    );
    if (updatedBaseline == initialData) {
      return;
    }

    setState(
      ServerDetailsState.idle(
        data: stored.copyWith(
          name: state.data.name,
          dnsServers: state.data.dnsServers,
          routingProfileId: state.data.routingProfileId,
          selected: initialData.selected,
        ),
        initialData: updatedBaseline,
        routingProfiles: state.routingProfiles,
        fieldErrors: state.fieldErrors,
      ),
    );
  });

  void pickPemCertificate() => handle(
    () async {
      setState(
        ServerDetailsState.loading(
          data: state.data,
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );
      final certificate = await _repository.pickCertificate();
      if (certificate == null) {
        return;
      }
      setState(
        ServerDetailsState.idle(
          data: state.data.copyWith(
            certificate: ValueData(
              certificate,
            ),
          ),
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  void clearPemCertificate() => handle(
    () async {
      setState(
        ServerDetailsState.idle(
          data: state.data.copyWith(
            certificate: const ValueData(null),
          ),
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  void dataChanged({
    String? serverName,
    String? ipAddress,
    String? domain,
    String? username,
    String? password,
    bool? enableIpv6,
    String? pathToPemFile,
    VpnProtocol? protocol,
    TlsFingerprint? tlsFingerprint,
    String? routingProfileId,
    List<String>? dnsServers,
    ValueData<String>? clientRandom,
    TlsAuthenticationType? tlsAuthenticationType,
    ValueData<String>? clientRandomAuthKey,
    ValueData<String>? customSni,
  }) => handle(
    () {
      final currentData = state.data;
      final ServerData data;
      if (currentData.subscriptionUrl == null) {
        data = currentData.copyWith(
          name: serverName,
          ipAddress: (ipAddress ?? currentData.ipAddress).trim(),
          domain: (domain ?? currentData.domain).trim(),
          username: (username ?? currentData.username).trim(),
          password: (password ?? currentData.password).trim(),
          vpnProtocol: protocol,
          tlsFingerprint: tlsFingerprint,
          routingProfileId: routingProfileId,
          dnsServers: dnsServers,
          ipv6: enableIpv6,
          tlsPrefix: clientRandom,
          tlsAuthenticationType: tlsAuthenticationType,
          clientRandomAuthKey: clientRandomAuthKey,
          customSni: customSni == null ? null : ValueData(customSni.value?.trim()),
        );
      } else {
        data = currentData.copyWith(
          name: serverName,
          dnsServers: dnsServers,
          routingProfileId: routingProfileId,
        );
      }
      final tlsChanged = clientRandom != null || clientRandomAuthKey != null || tlsAuthenticationType != null;

      setState(
        ServerDetailsState.idle(
          fieldErrors: tlsChanged ? _getFieldErrorsWithTlsLengthCheck(data) : state.fieldErrors,
          initialData: state.initialData,
          routingProfiles: state.routingProfiles,
          data: data,
        ),
      );
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  void submit(void Function(String name) onSaved) => handle(
    () async {
      final currentData = state.data;
      final normalizeEndpoint = currentData.subscriptionUrl == null;
      final normalizedData = currentData.copyWith(
        name: currentData.name.trim(),
        ipAddress: normalizeEndpoint ? currentData.ipAddress.trim() : null,
        domain: normalizeEndpoint ? currentData.domain.trim() : null,
        username: normalizeEndpoint ? currentData.username.trim() : null,
        password: normalizeEndpoint ? currentData.password.trim() : null,
        dnsServers: _normalizeDnsServers(currentData.dnsServers),
        customSni: normalizeEndpoint ? ValueData(currentData.customSni?.trim()) : null,
      );
      setState(
        ServerDetailsState.loading(
          data: normalizedData,
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );

      final servers = await _repository.getAllServers();

      final List<PresentationField> filedErrors = _detailsService.validateData(
        data: state.data,
        otherServersNames: servers.map((server) => server.serverData.name).toSet()
          ..remove(
            state.initialData.name,
          ),
      );

      if (filedErrors.isEmpty) {
        final request = state.data.copyWith(
          tlsPrefix: ValueData(state.data.tlsPrefix?.trim()),
          clientRandomAuthKey: ValueData(state.data.clientRandomAuthKey?.trim()),
        );

        if (_serverId != null) {
          await _repository.setNewServer(
            id: _serverId,
            request: request,
          );
        } else {
          await _repository.addNewServer(
            request: request,
          );
        }
        onSaved(
          state.data.name,
        );
      }

      setState(
        ServerDetailsState.idle(
          data: state.data,
          initialData: state.initialData,
          fieldErrors: filedErrors,
          routingProfiles: state.routingProfiles,
        ),
      );
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  void delete(
    void Function(String name) onDeleted,
  ) => handle(
    () async {
      setState(
        ServerDetailsState.loading(
          data: state.data,
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );

      await _repository.removeServer(serverId: _serverId!);

      setState(
        ServerDetailsState.idle(
          data: state.data,
          initialData: state.initialData,
          fieldErrors: state.fieldErrors,
          routingProfiles: state.routingProfiles,
        ),
      );

      onDeleted(
        state.data.name,
      );
    },
    errorHandler: _onError,
    completionHandler: _onCompleted,
  );

  List<String> _normalizeDnsServers(List<String> dnsServers) =>
      dnsServers.map((address) => address.trim()).where((address) => address.isNotEmpty).toList();

  List<PresentationField> _getFieldErrorsWithTlsLengthCheck(ServerData data) {
    final lengthError = _detailsService.validateTlsInputLength(data);

    return [
      ?lengthError,
      ...state.fieldErrors.where((error) => error.code != PresentationFieldExceptionCode.maxLengthExceeded),
    ];
  }

  PresentationException _parseException(Object? exception) =>
      ExceptionUtils.toPresentationException(exception: exception);

  Future<void> _onError(Object? error, StackTrace _) async {
    final presentationException = _parseException(error);

    setState(
      ServerDetailsState.exception(
        exception: presentationException,
        data: state.data,
        initialData: state.initialData,
        fieldErrors: state.fieldErrors,
        routingProfiles: state.routingProfiles,
      ),
    );
  }

  Future<void> _onCompleted() async => setState(
    ServerDetailsState.idle(
      data: state.data,
      initialData: state.initialData,
      fieldErrors: state.fieldErrors,
      routingProfiles: state.routingProfiles,
    ),
  );
}
