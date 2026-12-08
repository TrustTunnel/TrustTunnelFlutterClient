import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/widgets.dart';

/// A circular loading indicator with a 1.76-second cycle.
///
/// Shows the middle frame when the platform requests less motion.
class CustomCircleLoader extends StatefulWidget {
  /// Creates a loading indicator with the specified size and color.
  const CustomCircleLoader({
    super.key,
    this.size = 24.0,
    required this.color,
    this.semanticsLabel,
  }) : assert(size > 0 && size < double.infinity);

  /// The requested side length in logical pixels, before layout constraints apply.
  ///
  /// The default is 24.
  final double size;

  /// The stroke color of the three arcs.
  final Color color;

  /// The optional accessibility label for the loading indicator.
  final String? semanticsLabel;

  @override
  State<CustomCircleLoader> createState() => _CustomCircleLoaderState();
}

class _CustomCircleLoaderState extends State<CustomCircleLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1760),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.value = 0.5;
    } else if (!_animation.isAnimating) {
      _animation.repeat();
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.semanticsLabel,
    role: SemanticsRole.loadingSpinner,
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _CirclePainter(
          animation: _animation,
          size: widget.size,
          color: widget.color,
        ),
        willChange: _animation.isAnimating,
      ),
    ),
  );

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }
}

class _CirclePainter extends CustomPainter {
  static const _turn = 2 * math.pi;

  static const _parentScale = 0.08341;
  static const _shapeScale = 1.08669 * _parentScale;

  // Trim Paths percentages at the start and midpoint of the Lottie cycle.
  // The midpoint entries follow the original layer order.
  static const _initialStart = 49.9;
  static const _initialEnd = 50.1;

  static const _midpointTrims = [
    (29.9, 70.1),
    (14.9, 19.1),
    (6.9, 7.1),
  ];
  static final _circle = Rect.fromCircle(
    center: const Offset(
      11.83 + 0.385 * _parentScale,
      11.83 + 0.348 * _parentScale,
    ),
    radius: 98.5 * _shapeScale,
  );
  final Animation<double> _animation;
  final double _size;

  final Paint _stroke;
  _CirclePainter({
    required Animation<double> animation,
    required this._size,
    required Color color,
  }) : _animation = animation,
       _stroke = (Paint()
         ..color = color
         ..style = PaintingStyle.stroke
         ..strokeCap = StrokeCap.round
         ..strokeWidth = 22 * _shapeScale),
       super(repaint: animation);

  // Lottie rounds the Trim Paths values to 0.0001 turns.
  static double _trimTurn(double offset, double percent) => ((offset + percent / 100) * 10000).round() / 10000;

  static double _trimEasing(double x) {
    double t = x;
    for (int i = 0; i < 2; i++) {
      final estimate = t * (0.999 + t * (0.003 - 0.002 * t));
      final slope = 0.999 + 0.006 * t * (1 - t);
      t -= (estimate - x) / slope;
    }

    return t * t * (3 - 2 * t);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final needsTransform = size != Size.square(_size);
    if (needsTransform) {
      final side = size.shortestSide;
      canvas.save();
      canvas.translate((size.width - side) / 2, (size.height - side) / 2);
      canvas.scale(side / _size);
    }

    final phase = _animation.value;
    final halfCycle = phase * 2;
    final isSecondHalf = halfCycle >= 1;
    final eased = _trimEasing(isSecondHalf ? halfCycle - 1 : halfCycle);
    final expansion = isSecondHalf ? 1 - eased : eased;
    for (final (midpointStart, midpointEnd) in _midpointTrims) {
      final start = _trimTurn(phase, _initialStart + (midpointStart - _initialStart) * expansion);
      final end = _trimTurn(phase, _initialEnd + (midpointEnd - _initialEnd) * expansion);
      // The Trim Paths offset and the layer each rotate once per cycle.
      canvas.drawArc(
        _circle,
        _turn * (start + phase - 0.25),
        _turn * (end - start),
        false,
        _stroke,
      );
    }

    if (needsTransform) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CirclePainter oldDelegate) =>
      oldDelegate._animation != _animation || oldDelegate._stroke.color != _stroke.color;
}
