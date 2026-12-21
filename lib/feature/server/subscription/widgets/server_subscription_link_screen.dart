import 'dart:async';

import 'package:flutter/material.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/error/exception_utils.dart';
import 'package:trusttunnel/common/error/model/domain_exception.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/localization/localization.dart';
import 'package:trusttunnel/data/model/server_data.dart';
import 'package:trusttunnel/feature/server/subscription/dialogs/server_subscription_link_help_dialog.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/scope/server_subscription_link_scope_controller.dart';
import 'package:trusttunnel/feature/server/subscription/widgets/server_subscription_credentials_screen.dart';
import 'package:trusttunnel/widgets/custom_app_bar.dart';
import 'package:trusttunnel/widgets/custom_circle_loader.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';
import 'package:trusttunnel/widgets/inputs/custom_text_field.dart';
import 'package:trusttunnel/widgets/scaffold_wrapper.dart';

class ServerSubscriptionLinkScreen extends StatefulWidget {
  final ServerData? initialSubscriptionData;

  const ServerSubscriptionLinkScreen({
    super.key,
    this.initialSubscriptionData,
  });

  @override
  State<ServerSubscriptionLinkScreen> createState() => _ServerSubscriptionLinkScreenState();
}

class _ServerSubscriptionLinkScreenState extends State<ServerSubscriptionLinkScreen> {
  late final ValueNotifier<String?> _stackIndexNotifier;

  @override
  void initState() {
    super.initState();
    _stackIndexNotifier = ValueNotifier<String?>(null);
  }

  @override
  Widget build(BuildContext context) => ServerSubscriptionLinkScope(
    initialSubscriptionData: widget.initialSubscriptionData,
    onResult: (result) {
      if (!context.mounted) {
        return;
      }

      if (ModalRoute.of(context)?.isCurrent ?? false) {
        context.pop(result: result);

        return;
      }

      Navigator.of(context).pop(result);
    },
    child: ValueListenableBuilder<String?>(
      valueListenable: _stackIndexNotifier,
      builder: (context, parsedLink, _) {
        final index = parsedLink == null ? 0 : 1;

        return IndexedStack(
          index: index,
          children: [
            _ServerSubscriptionLinkForm(
              initialLink: widget.initialSubscriptionData?.subscriptionUrl?.displayUri.toString() ?? '',
              onAuthorizationRequired: (link) {
                _stackIndexNotifier.value = link;
              },
            ),
            PopScope(
              canPop: index == 0,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) {
                  _stackIndexNotifier.value = null;
                }
              },
              child: ServerSubscriptionCredentialsScreen(
                key: ValueKey(parsedLink),
                link: parsedLink ?? '',
              ),
            ),
          ],
        );
      },
    ),
  );

  @override
  void dispose() {
    _stackIndexNotifier.dispose();

    super.dispose();
  }
}

class _ServerSubscriptionLinkForm extends StatefulWidget {
  final String initialLink;

  final ValueChanged<String> onAuthorizationRequired;

  const _ServerSubscriptionLinkForm({
    required this.initialLink,
    required this.onAuthorizationRequired,
  });

  @override
  State<_ServerSubscriptionLinkForm> createState() => _ServerSubscriptionLinkFormState();
}

class _ServerSubscriptionLinkFormState extends State<_ServerSubscriptionLinkForm> {
  late ServerSubscriptionLinkScopeController _linkScopeController;

  late final TextEditingController _linkController;
  late final ValueNotifier<bool> _validationPassNotifier;

  String? _errorText;

  @override
  void initState() {
    super.initState();
    _linkController = TextEditingController(text: widget.initialLink);
    _validationPassNotifier = ValueNotifier(widget.initialLink.trim().isNotEmpty);
    _linkScopeController = ServerSubscriptionLinkScope.controllerOf(context, listen: false);
    _linkController.addListener(_updateValidationStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _linkScopeController = ServerSubscriptionLinkScope.controllerOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final loading = _linkScopeController.loading;
    final loadingTextStyle = loading ? context.textTheme.bodyLarge?.copyWith(color: context.colors.contrast1) : null;

    return ScaffoldWrapper(
      child: Scaffold(
        appBar: CustomAppBar(
          title: context.ln.addServer,
          leadingIconType: AppBarLeadingIconType.back,
          centerTitle: true,
          onBackPressed: () => Navigator.of(context).maybePop(),
          actions: [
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
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: CustomTextField(
                      controller: _linkController,
                      enabled: !loading,
                      textStyle: loadingTextStyle,
                      showSeparatedErrorIcon: true,
                      label: context.ln.serverLinkLabel,
                      helper: context.ln.serverLinkFormats,
                      error: _errorText,
                      keyboardType: TextInputType.url,
                      onChanged: (_) => _clearError(),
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
                    minWidth: context.isMobileBreakpoint ? double.infinity : 105.0,
                  ),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _validationPassNotifier,
                    builder: (context, passesValidation, child) => FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      onPressed: loading || !passesValidation ? null : _submit,
                      child: child,
                    ),
                    child: Text(context.ln.serverLinkContinue),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _updateValidationStatus() {
    final shouldPassValidation = _linkController.text.trim().isNotEmpty;

    if (_validationPassNotifier.value != shouldPassValidation) {
      _validationPassNotifier.value = shouldPassValidation;
    }
  }

  void _clearError() {
    if (_errorText != null) {
      setState(() => _errorText = null);
    }
  }

  void _submit() {
    if (_linkScopeController.loading) {
      return;
    }

    FocusScope.of(context).unfocus();
    _clearError();
    final link = _linkController.text.trim();
    _linkScopeController.submitLink(
      link: link,
      onError: (error) => _onError(error, link),
    );
  }

  void _onError(DomainException error, String link) {
    if (!mounted) {
      return;
    }

    if (error is UnauthorizedSubscriptionUrlException) {
      widget.onAuthorizationRequired(link);

      return;
    }

    setState(() => _errorText = ExceptionUtils.getDomainExceptionString(error, context.ln));
  }

  @override
  void dispose() {
    _linkController.removeListener(_updateValidationStatus);
    _linkController.dispose();
    _validationPassNotifier.dispose();
    super.dispose();
  }
}
