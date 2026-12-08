import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/error/model/enum/presentation_field_name.dart';
import 'package:trusttunnel/common/error/model/presentation_field.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/extensions/locale_enum_extension.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/common/models/value_data.dart';
import 'package:trusttunnel/common/utils/routing_profile_utils.dart';
import 'package:trusttunnel/common/utils/validation_utils.dart';
import 'package:trusttunnel/data/model/routing_profile.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/data/model/tls_authentication_type.dart';
import 'package:trusttunnel/data/model/tls_fingerprint.dart';
import 'package:trusttunnel/data/model/vpn_protocol.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope.dart';
import 'package:trusttunnel/feature/server/server_details/widgets/scope/server_details_scope_aspect.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/subscription_details_section.dart';
import 'package:trusttunnel/widgets/buttons/custom_icon_button.dart';
import 'package:trusttunnel/widgets/inputs/custom_text_field.dart';
import 'package:trusttunnel/widgets/menu/custom_dropdown_menu.dart';

class ServerDetailsForm extends StatefulWidget {
  const ServerDetailsForm({super.key});

  @override
  State<ServerDetailsForm> createState() => _ServerDetailsFormState();
}

class _ServerDetailsFormState extends State<ServerDetailsForm> {
  late ServerData _formData;
  late List<PresentationField> _fieldErrors;
  late List<RoutingProfile> _routingProfiles;
  late RoutingProfile _pickedRoutingProfile;
  late final String? _serverId;
  late final ValueNotifier<bool> _isPasswordVisibleNotifier;

  bool get _isManagedBySubscription => _formData.subscriptionUrl != null;

  @override
  void initState() {
    super.initState();
    final controller = ServerDetailsScope.controllerOf(context, listen: false);
    _serverId = controller.id;
    _formData = controller.data;
    _fieldErrors = controller.fieldErrors;
    _routingProfiles = controller.routingProfiles;
    _pickedRoutingProfile = _getSelectedRoutingProfile(_routingProfiles, _formData.routingProfileId);
    _isPasswordVisibleNotifier = ValueNotifier<bool>(false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dataSpecific = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.data,
    );

    _fieldErrors = ServerDetailsScope.controllerOf(
      context,
      aspect: ServerDetailsScopeAspect.fieldErrors,
    ).fieldErrors;

    _formData = dataSpecific.data;
    _routingProfiles = dataSpecific.routingProfiles;
    _pickedRoutingProfile = _getSelectedRoutingProfile(_routingProfiles, _formData.routingProfileId);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16.0),
    children: [
      CustomTextField(
        value: _formData.name,
        label: context.ln.serverName,
        hint: context.ln.serverName,
        onChanged: (serverName) => _onDataChanged(
          context,
          serverName: serverName,
        ),
        error: ValidationUtils.getErrorString(
          context,
          _fieldErrors,
          PresentationFieldName.serverName,
        ),
      ),
      if (_isManagedBySubscription && _serverId != null) ...[
        const SizedBox(height: 16),
        SubscriptionDetailsSection(
          serverId: _serverId,
          url: _formData.subscriptionUrl!,
          lastFetchedAt: _formData.subscriptionLastFetchedAt,
        ),
      ],
      const SizedBox(height: 32),
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 32,
        children: [
          CustomTextField(
            enabled: !_isManagedBySubscription,
            value: _formData.ipAddress,
            label: context.ln.enterIpAddressLabel,
            hint: context.ln.enterIpAddressHint,
            helper: context.ln.enterIpAddressHelper,
            onChanged: (ipAddress) => _onDataChanged(
              context,
              ipAddress: ipAddress,
            ),
            error: ValidationUtils.getErrorString(
              context,
              _fieldErrors,
              PresentationFieldName.ipAddress,
            ),
          ),
          CustomTextField(
            enabled: !_isManagedBySubscription,
            value: _formData.domain,
            label: context.ln.enterDomainLabel,
            hint: context.ln.enterDomainHint,
            onChanged: (domain) => _onDataChanged(
              context,
              domain: domain,
            ),
            error: ValidationUtils.getErrorString(
              context,
              _fieldErrors,
              PresentationFieldName.domain,
            ),
          ),
          CustomTextField(
            enabled: !_isManagedBySubscription,
            value: _formData.username,
            label: context.ln.username,
            hint: context.ln.enterUsername,
            onChanged: (username) => _onDataChanged(
              context,
              username: username,
            ),
            error: ValidationUtils.getErrorString(
              context,
              _fieldErrors,
              PresentationFieldName.userName,
            ),
          ),
          if (_isManagedBySubscription)
            CustomTextField(
              value: _formData.password,
              label: context.ln.password,
              enabled: false,
              obscureText: true,
              showClearButton: false,
            )
          else
            ListenableBuilder(
              listenable: _isPasswordVisibleNotifier,
              builder: (context, _) => CustomTextField.customSuffixIcon(
                value: _formData.password,
                label: context.ln.password,
                hint: context.ln.enterPassword,
                obscureText: !_isPasswordVisibleNotifier.value,
                onChanged: (password) => _onDataChanged(
                  context,
                  password: password,
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisibleNotifier.value ? AssetIcons.eye : AssetIcons.eyeClosed,
                  ),
                  onPressed: () => _isPasswordVisibleNotifier.value = !_isPasswordVisibleNotifier.value,
                ),
                error: ValidationUtils.getErrorString(
                  context,
                  _fieldErrors,
                  PresentationFieldName.password,
                ),
              ),
            ),
          CustomDropdownMenu<RoutingProfile>.expanded(
            value: _pickedRoutingProfile,
            values: _routingProfiles,
            toText: (value) => RoutingProfileUtils.displayName(
              name: value.data.name,
              defaultProfileName: context.ln.defaultProfile,
            ),
            labelText: context.ln.routingProfile,
            onChanged: (profile) => _onDataChanged(
              context,
              routingProfileId: profile?.id,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: CustomTextField(
              value: _formData.dnsServers.join('\n'),
              hint: context.ln.enterDnsServerHint,
              label: context.ln.enterDnsServerLabel,
              helper: context.ln.enterDnsServerHelper,
              minLines: 1,
              maxLines: 4,
              maintainHintSize: false,
              onChanged: (dns) => _onDataChanged(
                context,
                dnsServers: dns.isEmpty ? const [] : dns.split('\n'),
              ),
              error: ValidationUtils.getErrorString(
                context,
                _fieldErrors,
                PresentationFieldName.dnsServers,
              ),
            ),
          ),
        ],
      ),
      Padding(
        padding: EdgeInsets.only(top: context.isMobileBreakpoint ? 32 : 16, bottom: 12),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            context.ln.advanced,
            style: context.textTheme.titleMedium,
          ),
        ),
      ),
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 32,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: CustomDropdownMenu<VpnProtocol>.expanded(
              value: _formData.vpnProtocol,
              enabled: !_isManagedBySubscription,
              values: VpnProtocol.values,
              toText: (value) => value.localized(context),
              labelText: context.ln.protocol,
              onChanged: (protocol) => _onDataChanged(
                context,
                protocol: protocol,
              ),
            ),
          ),
          CustomDropdownMenu<TlsFingerprint>.expanded(
            value: _formData.tlsFingerprint,
            enabled: !_isManagedBySubscription,
            values: TlsFingerprint.values,
            toText: (value) => value.localized(context),
            labelText: context.ln.tlsFingerprint,
            onChanged: (fingerprint) => _onDataChanged(
              context,
              tlsFingerprint: fingerprint,
            ),
          ),
          CustomTextField(
            enabled: !_isManagedBySubscription,
            value: _formData.customSni,
            label: context.ln.customSniLabel,
            hint: context.ln.customSniHint,
            onChanged: (domain) => _onDataChanged(
              context,
              customSni: ValueData(domain.trim().isEmpty ? null : domain),
            ),
            error: ValidationUtils.getErrorString(
              context,
              _fieldErrors,
              PresentationFieldName.sni,
            ),
          ),
          CustomDropdownMenu<TlsAuthenticationType>.expanded(
            value: _formData.tlsAuthenticationType,
            enabled: !_isManagedBySubscription,
            values: TlsAuthenticationType.values,
            toText: (value) => value.localized(context),
            labelText: context.ln.tlsAuthenticationType,
            onChanged: (type) => _onDataChanged(context, tlsAuthenticationType: type),
          ),
          _TlsAuthenticationField(
            data: _formData,
            fieldErrors: _fieldErrors,
            onClientRandomChanged: (value) => _onDataChanged(
              context,
              clientRandom: ValueData(value.isEmpty ? null : value),
            ),
            onClientRandomAuthKeyChanged: (value) => _onDataChanged(
              context,
              clientRandomAuthKey: ValueData(value.isEmpty ? null : value),
            ),
          ),
        ],
      ),
      const SizedBox(
        height: 16,
      ),
      CustomTextField.customSuffixIcon(
        value: _formData.certificate?.name,
        enabled: !_isManagedBySubscription,
        label: context.ln.pemLabel,
        hint: context.ln.importHint,
        readOnly: true,
        suffixIcon: _isManagedBySubscription
            ? const Icon(AssetIcons.attach)
            : _formData.certificate != null
            ? CustomIconButton(
                icon: AssetIcons.close,
                onPressed: () => _onClearPemCertificatePressed(
                  context,
                ),
              )
            : CustomIconButton(
                icon: AssetIcons.attach,
                onPressed: () => _onSelectPemCertificatePressed(
                  context,
                ),
              ),
        error: ValidationUtils.getErrorString(
          context,
          _fieldErrors,
          PresentationFieldName.certificate,
        ),
      ),
      const SizedBox(
        height: 16,
      ),
      CheckboxListTile(
        value: _formData.ipv6,
        title: Text(
          context.ln.ipv6Label,
          style: _isManagedBySubscription ? TextStyle(color: context.colors.neutralBlack) : null,
        ),
        fillColor: _isManagedBySubscription
            ? WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected) ? context.colors.blend3 : null,
              )
            : null,
        contentPadding: const EdgeInsets.all(4),
        onChanged: _isManagedBySubscription ? null : (value) => _onDataChanged(context, enableIpv6: value),
      ),
    ],
  );

  RoutingProfile _getSelectedRoutingProfile(List<RoutingProfile> availableRoutingProfiles, String routingProfileId) =>
      availableRoutingProfiles.firstWhereOrNull((profile) => profile.id == routingProfileId) ??
      availableRoutingProfiles.firstWhere((profile) => profile.id == RoutingProfileUtils.defaultRoutingProfileId);

  void _onSelectPemCertificatePressed(
    BuildContext context,
  ) => ServerDetailsScope.controllerOf(context, listen: false).pickPemCertificate();

  void _onClearPemCertificatePressed(
    BuildContext context,
  ) => ServerDetailsScope.controllerOf(context, listen: false).clearPemCertificate();

  void _onDataChanged(
    BuildContext context, {
    String? serverName,
    String? ipAddress,
    String? domain,
    String? username,
    String? password,
    ValueData<String>? clientRandom,
    TlsAuthenticationType? tlsAuthenticationType,
    ValueData<String>? clientRandomAuthKey,
    bool? enableIpv6,
    VpnProtocol? protocol,
    TlsFingerprint? tlsFingerprint,
    String? routingProfileId,
    List<String>? dnsServers,
    ValueData<String>? customSni,
  }) =>
      ServerDetailsScope.controllerOf(
        context,
        listen: false,
      ).changeData(
        serverName: serverName,
        ipAddress: ipAddress,
        domain: domain,
        username: username,
        password: password,
        protocol: protocol,
        tlsFingerprint: tlsFingerprint,
        clientRandom: clientRandom,
        tlsAuthenticationType: tlsAuthenticationType,
        clientRandomAuthKey: clientRandomAuthKey,
        enableIpv6: enableIpv6,
        routingProfileId: routingProfileId,
        dnsServers: dnsServers,
        customSni: customSni,
      );

  @override
  void dispose() {
    _isPasswordVisibleNotifier.dispose();
    super.dispose();
  }
}

class _TlsAuthenticationField extends StatelessWidget {
  final ServerData data;
  final List<PresentationField> fieldErrors;
  final ValueChanged<String> onClientRandomChanged;
  final ValueChanged<String> onClientRandomAuthKeyChanged;

  const _TlsAuthenticationField({
    required this.data,
    required this.fieldErrors,
    required this.onClientRandomChanged,
    required this.onClientRandomAuthKeyChanged,
  });

  @override
  Widget build(BuildContext context) => switch (data.tlsAuthenticationType) {
    TlsAuthenticationType.clientRandom => CustomTextField(
      key: const ValueKey(TlsAuthenticationType.clientRandom),
      value: data.tlsPrefix,
      enabled: data.subscriptionUrl == null,
      hint: context.ln.clientRandomHint,
      label: context.ln.clientRandomLabel,
      helper: context.ln.clientRandomHelper,
      onChanged: onClientRandomChanged,
      error: _getTlsError(context),
    ),
    TlsAuthenticationType.clientRandomAuthKey => CustomTextField(
      key: const ValueKey(TlsAuthenticationType.clientRandomAuthKey),
      value: data.clientRandomAuthKey,
      enabled: data.subscriptionUrl == null,
      hint: context.ln.clientRandomAuthKeyHint,
      label: context.ln.clientRandomAuthKeyLabel,
      helper: context.ln.clientRandomAuthKeyHelper,
      onChanged: onClientRandomAuthKeyChanged,
      error: _getTlsError(context),
    ),
  };

  String? _getTlsError(BuildContext context) {
    final tlsErrorFields = switch (data.tlsAuthenticationType) {
      TlsAuthenticationType.clientRandom => const [
        PresentationFieldName.clientRandom,
        PresentationFieldName.clientRandomMask,
        PresentationFieldName.clientRandomValue,
      ],
      TlsAuthenticationType.clientRandomAuthKey => const [
        PresentationFieldName.clientRandomAuthKey,
        PresentationFieldName.clientRandomAuthKeySlash,
        PresentationFieldName.clientRandomAuthKeyValue,
      ],
    };

    return tlsErrorFields
        .map(
          (field) => ValidationUtils.getErrorString(
            context,
            fieldErrors,
            field,
          ),
        )
        .whereType<String>()
        .firstOrNull;
  }
}
