import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:trusttunnel/common/assets/asset_icons.dart';
import 'package:trusttunnel/common/extensions/context_extensions.dart';
import 'package:trusttunnel/widgets/buttons/custom_icon_button.dart';
import 'package:trusttunnel/widgets/custom_icon.dart';

/// A refresh action that rotates while the caller reports loading.
///
/// Presses remain disabled until the rotation stops after [loading] becomes false.
class AnimatedRefreshButton extends StatefulWidget {
  final bool loading;
  final VoidCallback onPressed;
  final Duration animationDuration;
  final String? tooltip;

  const AnimatedRefreshButton({
    super.key,
    required this.onPressed,
    this.animationDuration = const Duration(seconds: 1, milliseconds: 300),
    this.tooltip,
    this.loading = false,
  });
  @override
  State<AnimatedRefreshButton> createState() => _AnimatedRefreshButtonState();
}

class _AnimatedRefreshButtonState extends State<AnimatedRefreshButton> with TickerProviderStateMixin {
  late bool _dataLoading;
  late bool _animationLoadingStatus;

  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _dataLoading = widget.loading;
    _controller = AnimationController(vsync: this, duration: widget.animationDuration);
    _animation = ReverseAnimation(CurvedAnimation(parent: _controller, curve: Curves.linear));

    if (_dataLoading) {
      _controller.repeat();
    }

    _animationLoadingStatus = _dataLoading && _controller.isAnimating;
    _controller.addStatusListener(_animationStatusListener);
  }

  @override
  void didUpdateWidget(covariant AnimatedRefreshButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loading != widget.loading) {
      _updateAnimation();
    }

    if (oldWidget.animationDuration != widget.animationDuration) {
      _controller.duration = widget.animationDuration;
    }
  }

  @override
  Widget build(BuildContext context) => CustomIconButton.custom(
    onPressed: _animationLoadingStatus ? null : widget.onPressed,
    iconWidget: RepaintBoundary(
      child: RotationTransition(
        turns: _animation,
        child: CustomIcon(
          icon: AssetIcons.update,
          color: context.theme.iconTheme.color,
        ),
      ),
    ),
  );

  void _updateAnimation() {
    _dataLoading = widget.loading;
    if (widget.loading) {
      _animationLoadingStatus = true;
      _controller.repeat();
    } else {
      final animateToValue = (0.5 - _animation.value).abs() > (1 - _animation.value) ? 0.5 : 1.0;
      _controller.animateTo(animateToValue);
    }
  }

  void _animationStatusListener(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _animationLoadingStatus = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_animationStatusListener);
    _controller.dispose();
    super.dispose();
  }
}
