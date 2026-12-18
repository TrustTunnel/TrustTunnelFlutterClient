import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/common/extensions/theme_extensions.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';

class CustomTextField extends StatefulWidget {
  final String? value;
  final String? hint;
  final String? helper;
  final String? error;
  final bool enabled;
  final bool readOnly;
  final String? label;
  final int? maxLines;
  final int? minLines;
  final bool showClearButton;
  final Widget? suffixIcon;
  final int? maxLength;
  final bool obscureText;
  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final SpellCheckService? spellCheckService;
  final Widget? counter;

  /// Overrides the style of the entered text, including when the field is disabled.
  final TextStyle? textStyle;

  /// Shows an error icon with a vertical separator when [error] is set.
  final bool showSeparatedErrorIcon;

  /// Whether the hidden hint still takes up space. Defaults to true.
  final bool maintainHintSize;

  const CustomTextField({
    super.key,
    this.value,
    this.hint,
    this.helper,
    this.error,
    this.enabled = true,
    this.readOnly = false,
    this.showClearButton = true,
    this.label,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.autofocus = false,
    this.inputFormatters,
    this.controller,
    this.onChanged,
    this.validator,
    this.spellCheckService,
    this.counter,
    this.textStyle,
    this.showSeparatedErrorIcon = false,
    this.obscureText = false,
    this.maintainHintSize = true,
  }) : suffixIcon = null,
       assert(
         (maxLines == null) || (minLines == null) || (maxLines >= minLines),
         "minLines can't be greater than maxLines",
       );

  const CustomTextField.customSuffixIcon({
    super.key,
    required this.suffixIcon,
    this.value,
    this.hint,
    this.maintainHintSize = true,
    this.helper,
    this.error,
    this.enabled = true,
    this.readOnly = false,
    this.label,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.autofocus = false,
    this.inputFormatters,
    this.controller,
    this.onChanged,
    this.validator,
    this.spellCheckService,
    this.counter,
    this.textStyle,
    this.showSeparatedErrorIcon = false,
    this.obscureText = false,
  }) : showClearButton = false,
       assert(suffixIcon != null),
       assert(
         (maxLines == null) || (minLines == null) || (maxLines >= minLines),
         "minLines can't be greater than maxLines",
       );

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late final TextEditingController _controller;
  late final FocusScopeNode _focusNode;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    final controller = widget.controller;
    if (controller == null) {
      _controller = TextEditingController(text: widget.value ?? '');
    } else {
      _controller = controller;
    }
    _focusNode = FocusScopeNode(traversalEdgeBehavior: TraversalEdgeBehavior.parentScope);
  }

  @override
  void didUpdateWidget(CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != null) {
      return;
    }

    final newText = widget.value;

    if (_controller.text != newText) {
      if (newText == null) {
        _controller.clear();
      } else {
        _controller.text = newText;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool emptyError = widget.error?.trim().isEmpty ?? false;

    final spellCheckConfig = widget.spellCheckService != null
        ? SpellCheckConfiguration(
            spellCheckService: widget.spellCheckService!,
            spellCheckSuggestionsToolbarBuilder: (_, editableTextState) =>
                AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState),
            misspelledTextStyle: context.theme.extension<CustomMissSpelledTextTheme>()?.apply(
              context.textTheme.bodyLarge ?? DefaultTextStyle.of(context).style,
            ),
          )
        : null;

    Widget? suffixIcon;
    if (widget.error != null && widget.showSeparatedErrorIcon) {
      suffixIcon = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?widget.suffixIcon,
          SizedBox(
            width: 1,
            height: 16,
            child: ColoredBox(color: context.colors.error),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: CustomIcon.medium(icon: AssetIcons.error, color: context.colors.error),
          ),
        ],
      );
    } else if (widget.suffixIcon != null || widget.error != null) {
      suffixIcon = Padding(
        padding: const EdgeInsets.all(4),
        child:
            widget.suffixIcon ??
            (widget.error != null
                ? Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CustomIcon.medium(
                      icon: AssetIcons.error,
                      color: context.colors.error,
                    ),
                  )
                : const SizedBox.shrink()),
      );
    }

    return FocusScope(
      node: _focusNode,
      skipTraversal: !widget.enabled,
      onFocusChange: _scrollToStartOnFocusLost,
      child: ListenableBuilder(
        listenable: _focusNode,
        builder: (context, child) => TextFormField(
          controller: _controller,
          style: widget.textStyle,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          scrollController: _scrollController,
          obscureText: widget.obscureText,
          cursorWidth: 1,
          autofocus: widget.autofocus,
          cursorHeight: context.textTheme.bodyLarge?.fontSize,
          textAlignVertical: TextAlignVertical.center,
          inputFormatters: widget.inputFormatters,
          autovalidateMode: AutovalidateMode.always,
          onChanged: widget.onChanged,
          minLines: widget.minLines,
          maxLines: widget.maxLines,
          maxLength: _focusNode.hasFocus ? widget.maxLength : null,
          keyboardType: widget.keyboardType,
          validator: widget.validator,
          spellCheckConfiguration: spellCheckConfig,
          decoration: InputDecoration(
            hintText: widget.hint,
            maintainHintSize: widget.maintainHintSize,
            helperText: widget.helper,
            labelText: widget.label,
            errorText: emptyError ? null : widget.error,
            error: emptyError ? const SizedBox.shrink() : null,
            counter: widget.counter,
            errorMaxLines: 3,
            suffixIcon: suffixIcon,
            helperMaxLines: 3,
          ),
        ),
      ),
    );
  }

  void _scrollToStartOnFocusLost(bool hasFocus) {
    if (!hasFocus) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    // Dispose of only the controller created internally
    if (widget.controller == null) {
      _controller.dispose();
    }
    _scrollController.dispose();
    _focusNode.dispose();

    super.dispose();
  }
}
