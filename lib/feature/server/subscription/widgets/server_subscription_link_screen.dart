import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/subscription/dialogs/server_subscription_link_help_dialog.dart';
import 'package:trusttunnel/feature/server/subscription/model/server_subscription_link_exception.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope_controller.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/custom_circle_loader.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';
import 'package:trusttunnel/widgets/inputs/custom_text_field.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

/// Accepts a TrustTunnel configuration link or an HTTPS subscription URL.
class ServerSubscriptionLinkScreen extends StatelessWidget {
  /// Initial endpoint data from a subscription link opened by the system.
  final ServerData? initialSubscriptionData;

  const ServerSubscriptionLinkScreen({
    super.key,
    this.initialSubscriptionData,
  });

  @override
  Widget build(BuildContext context) => ServerSubscriptionLinkScope(
    initialSubscriptionData: initialSubscriptionData,
    onResult: (result) {
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        context.pop(result: result);
      }
    },
    child: _ServerSubscriptionLinkForm(
      initialLink: initialSubscriptionData?.subscriptionUrl?.displayUri.toString() ?? '',
    ),
  );
}

class _ServerSubscriptionLinkForm extends StatefulWidget {
  final String initialLink;

  const _ServerSubscriptionLinkForm({required this.initialLink});

  @override
  State<_ServerSubscriptionLinkForm> createState() => _ServerSubscriptionLinkFormState();
}

class _ServerSubscriptionLinkFormState extends State<_ServerSubscriptionLinkForm> {
  late final ValueNotifier<String> _linkNotifier = ValueNotifier(widget.initialLink);
  late ServerSubscriptionLinkScopeController _linkScopeController;

  final ValueNotifier<String> _usernameNotifier = ValueNotifier('');
  final ValueNotifier<String> _passwordNotifier = ValueNotifier('');
  final ValueNotifier<bool> _isPasswordVisibleNotifier = ValueNotifier(false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _linkScopeController = ServerSubscriptionLinkScope.controllerOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final enteringCredentials = _linkScopeController.enteringCredentials;
    final minimumButtonWidth = enteringCredentials ? 74.0 : 105.0;
    final loading = _linkScopeController.loading;
    final loadingTextStyle = loading ? context.textTheme.bodyLarge?.copyWith(color: context.colors.contrast1) : null;
    final errorObject = _linkScopeController.error;
    final String? error = errorObject?.toLocalizedString(context);
    final invalidCredentials = errorObject is ServerLinkImportException && errorObject.isInvalidCredentials;

    return PopScope(
      canPop: !enteringCredentials && !loading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !loading && enteringCredentials) {
          _backToLink();
        }
      },
      child: Theme(
        data: loading ? _loadingTheme(context) : context.theme,
        child: ScaffoldWrapper(
          child: Scaffold(
            appBar: CustomAppBar(
              title: context.ln.addServer,
              leadingIconType: AppBarLeadingIconType.back,
              centerTitle: true,
              onBackPressed: () => Navigator.of(context).maybePop(),
              actions: [
                if (!enteringCredentials)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Semantics(
                      label: context.ln.serverLinkHelpTitle,
                      child: IconButton(
                        style: IconButton.styleFrom(fixedSize: const Size.square(48)),
                        icon: CustomIcon.medium(
                          icon: AssetIcons.status,
                          color: loading ? context.colors.contrast1 : context.colors.neutralBlack,
                        ),
                        onPressed: loading
                            ? null
                            : () => unawaited(
                                showDialog<void>(
                                  context: context,
                                  builder: (_) => const ServerSubscriptionLinkHelpDialog(),
                                ),
                              ),
                      ),
                    ),
                  ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ListView(
                        padding: const EdgeInsets.all(16),
                        children: enteringCredentials
                            ? [
                                Text(
                                  context.ln.serverLinkCredentialsPrompt,
                                  style: loadingTextStyle ?? context.textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 16),
                                CustomTextField(
                                  key: const ValueKey('linkUsername'),
                                  value: _usernameNotifier.value,
                                  enabled: !loading,
                                  textStyle: loadingTextStyle,
                                  label: context.ln.serverLinkUsername,
                                  error: invalidCredentials ? '' : null,
                                  onChanged: (value) {
                                    _usernameNotifier.value = value;
                                    _linkScopeController.credentialsChanged();
                                  },
                                ),
                                const SizedBox(height: 32),
                                ValueListenableBuilder<bool>(
                                  valueListenable: _isPasswordVisibleNotifier,
                                  builder: (context, isPasswordVisible, _) => CustomTextField.customSuffixIcon(
                                    key: const ValueKey('linkPassword'),
                                    value: _passwordNotifier.value,
                                    enabled: !loading,
                                    textStyle: loadingTextStyle,
                                    showSeparatedErrorIcon: true,
                                    label: context.ln.serverLinkPassword,
                                    hint: context.ln.enterPassword,
                                    obscureText: !isPasswordVisible,
                                    suffixIcon: Semantics(
                                      label: isPasswordVisible
                                          ? context.ln.serverLinkHidePassword
                                          : context.ln.serverLinkShowPassword,
                                      child: IconButton(
                                        icon: CustomIcon.medium(
                                          icon: isPasswordVisible ? AssetIcons.eye : AssetIcons.eyeClosed,
                                          color: loading ? context.colors.contrast1 : context.colors.neutralBlack,
                                        ),
                                        onPressed: loading ? null : () => _togglePasswordVisibility(isPasswordVisible),
                                      ),
                                    ),
                                    error: error,
                                    onChanged: (value) {
                                      _passwordNotifier.value = value;
                                      _linkScopeController.credentialsChanged();
                                    },
                                  ),
                                ),
                              ]
                            : [
                                CustomTextField(
                                  key: const ValueKey('serverLink'),
                                  value: _linkNotifier.value,
                                  enabled: !loading,
                                  textStyle: loadingTextStyle,
                                  showSeparatedErrorIcon: true,
                                  label: context.ln.serverLinkLabel,
                                  helper: context.ln.serverLinkFormats,
                                  error: error,
                                  keyboardType: TextInputType.url,
                                  onChanged: (value) {
                                    _linkNotifier.value = value;
                                    _linkScopeController.linkChanged();
                                  },
                                ),
                              ],
                      ),
                      if (loading) Center(child: CustomCircleLoader(color: context.colors.accent)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: context.isMobileBreakpoint ? double.infinity : minimumButtonWidth,
                      ),
                      child: ValueListenableBuilder<String>(
                        valueListenable: _linkNotifier,
                        builder: (context, link, child) => FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: loading || (!enteringCredentials && link.trim().isEmpty)
                              ? null
                              : () => _submit(enteringCredentials: enteringCredentials),
                          child: child,
                        ),
                        child: Text(enteringCredentials ? context.ln.add : context.ln.serverLinkContinue),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ThemeData _loadingTheme(BuildContext context) {
    final theme = context.theme;
    final color = context.colors.contrast1;
    final decoration = theme.inputDecorationTheme;
    const states = {WidgetState.disabled};

    return theme.copyWith(
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => CustomIcon.medium(icon: AssetIcons.arrowBack, color: color),
      ),
      appBarTheme: theme.appBarTheme.copyWith(
        foregroundColor: color,
        titleTextStyle: theme.appBarTheme.titleTextStyle?.copyWith(color: color),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: theme.filledButtonTheme.style?.copyWith(foregroundColor: WidgetStatePropertyAll(color)),
      ),
      inputDecorationTheme: decoration.copyWith(
        disabledBorder: OutlineInputBorder(borderSide: BorderSide(color: color)),
        labelStyle: WidgetStateProperty.resolveAs(decoration.labelStyle, states)?.copyWith(color: color),
        floatingLabelStyle: WidgetStateProperty.resolveAs(
          decoration.floatingLabelStyle,
          states,
        )?.copyWith(color: color),
        hintStyle: WidgetStateProperty.resolveAs(decoration.hintStyle, states)?.copyWith(color: color),
        helperStyle: WidgetStateProperty.resolveAs(decoration.helperStyle, states)?.copyWith(color: color),
      ),
    );
  }

  void _backToLink() {
    _usernameNotifier.value = '';
    _passwordNotifier.value = '';
    _isPasswordVisibleNotifier.value = false;
    _linkScopeController.returnToLink();
  }

  void _togglePasswordVisibility(bool isPasswordVisible) => _isPasswordVisibleNotifier.value = !isPasswordVisible;

  void _submit({required bool enteringCredentials}) {
    FocusScope.of(context).unfocus();
    if (enteringCredentials) {
      _linkScopeController.submitCredentials(
        username: _usernameNotifier.value,
        password: _passwordNotifier.value,
      );
    } else {
      _linkScopeController.submitLink(_linkNotifier.value.trim());
    }
  }

  @override
  void dispose() {
    _linkNotifier.dispose();
    _usernameNotifier.dispose();
    _passwordNotifier.dispose();
    _isPasswordVisibleNotifier.dispose();
    super.dispose();
  }
}
