import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/error/exception_utils.dart';
import 'package:trusttunnel/common/error/model/domain_exception.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/subscription_url.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope_controller.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/custom_circle_loader.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';
import 'package:trusttunnel/widgets/inputs/custom_text_field.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

/// Asks for the credentials that protect a subscription URL.
class ServerSubscriptionCredentialsScreen extends StatefulWidget {
  /// The subscription link that requested credentials.
  final String link;

  const ServerSubscriptionCredentialsScreen({
    super.key,
    required this.link,
  });

  @override
  State<ServerSubscriptionCredentialsScreen> createState() => _ServerSubscriptionCredentialsScreenState();
}

class _ServerSubscriptionCredentialsScreenState extends State<ServerSubscriptionCredentialsScreen> {
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final ValueNotifier<bool> _isPasswordVisibleNotifier;

  String? _errorText;

  late ServerSubscriptionLinkScopeController _controller;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _passwordController = TextEditingController();
    _isPasswordVisibleNotifier = ValueNotifier(false);
    _controller = ServerSubscriptionLinkScope.controllerOf(
      context,
      listen: false,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller = ServerSubscriptionLinkScope.controllerOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final bool loading = _controller.loading;

    return ScaffoldWrapper(
      child: Scaffold(
        appBar: CustomAppBar(
          title: context.ln.addServer,
          leadingIconType: AppBarLeadingIconType.back,
          centerTitle: true,
          onBackPressed: () => Navigator.of(context).maybePop(),
        ),
        body: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.ln.serverLinkCredentialsPrompt,
                          style: context.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        CustomTextField(
                          key: const ValueKey('linkUsername'),
                          controller: _usernameController,
                          enabled: !loading,
                          label: context.ln.serverLinkUsername,
                          error: _errorText != null ? '' : null,
                          onChanged: (_) => _clearError(),
                        ),
                        const SizedBox(height: 32),
                        ValueListenableBuilder<bool>(
                          valueListenable: _isPasswordVisibleNotifier,
                          builder: (context, isPasswordVisible, _) => CustomTextField.customSuffixIcon(
                            key: const ValueKey('linkPassword'),
                            controller: _passwordController,
                            enabled: !loading,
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
                                  color: context.colors.neutralBlack,
                                ),
                                onPressed: loading ? null : () => _togglePasswordVisibility(isPasswordVisible),
                              ),
                            ),
                            error: _errorText,
                            onChanged: (_) => _clearError(),
                          ),
                        ),
                      ],
                    ),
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
                    minWidth: context.isMobileBreakpoint ? double.infinity : 74.0,
                  ),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    onPressed: loading ? null : _submit,
                    child: Text(context.ln.add),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _togglePasswordVisibility(bool isPasswordVisible) => _isPasswordVisibleNotifier.value = !isPasswordVisible;

  void _clearError() {
    if (_errorText != null) {
      setState(() {
        _errorText = null;
      });
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    _clearError();
    final subscriptionUrl = SubscriptionUrl.tryParse(widget.link);
    final link = subscriptionUrl!
        .withCredentials(_usernameController.text, _passwordController.text)
        .requestUri
        .toString();

    _controller.submitLink(
      link: link,
      onError: _onError,
    );
  }

  void _onError(DomainException error) => setState(() {
    _errorText = ExceptionUtils.getDomainExceptionString(error, context.ln);
  });

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _isPasswordVisibleNotifier.dispose();
    super.dispose();
  }
}
