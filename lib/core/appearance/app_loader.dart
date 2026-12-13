import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'app_appearance.dart';
import 'appearance_scope.dart';

/// The app's loading indicator, drawn the way the dashboard set it (Mobile
/// settings > Loading screen): one of five shapes, in its colours and size.
/// Any argument given here wins over the dashboard (a white indicator on a
/// green button keeps its white).
///
/// See also `Shimmer`, which follows the same "hold still" rules.
class AppLoader extends StatefulWidget {
  const AppLoader({super.key, this.shape, this.color, this.track, this.size});

  final LoaderShape? shape;
  final Color? color;
  final Color? track;

  /// In design pixels (scaled with `.r`); null = the dashboard's size.
  final double? size;

  /// Tests switch the motion off so `pumpAndSettle` can finish (like
  /// [Shimmer.animate]); "reduce motion" on the phone does the same.
  @visibleForTesting
  static bool animate = true;

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    // A still indicator shows a quarter turn, not an empty frame.
    value: 0.25,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still =
        !AppLoader.animate ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (still) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = AppearanceScope.of(context);
    final shape = widget.shape ?? look.loaderShape;
    final side = (widget.size ?? look.loaderSize).r;
    final stroke = math.max(2.0, side / 11);
    final size = shape == LoaderShape.bar
        ? Size(side * 2.6, math.max(stroke, 4))
        : Size.square(side);
    return Semantics(
      label: 'loading',
      child: RepaintBoundary(
        child: CustomPaint(
          key: ValueKey('app-loader-${shape.key}'),
          size: size,
          painter: _LoaderPainter(
            animation: _c,
            shape: shape,
            color: widget.color ?? look.loaderColor,
            track: widget.track ?? look.loaderTrack,
            stroke: stroke,
          ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter({
    required this.animation,
    required this.shape,
    required this.color,
    required this.track,
    required this.stroke,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final LoaderShape shape;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    switch (shape) {
      case LoaderShape.arc:
        _ring(
          canvas,
          size,
          start: t * 2 * math.pi - math.pi / 2,
          sweep: math.pi / 2,
        );
      case LoaderShape.ring:
        // The arc grows and shrinks while it turns.
        final sweep =
            (0.1 + 0.6 * (0.5 - 0.5 * math.cos(t * 2 * math.pi))) * 2 * math.pi;
        _ring(canvas, size, start: t * 3 * math.pi - math.pi / 2, sweep: sweep);
      case LoaderShape.dots:
        _dots(canvas, size, t);
      case LoaderShape.pulse:
        _pulse(canvas, size, t);
      case LoaderShape.bar:
        _bar(canvas, size, t);
    }
  }

  void _ring(
    Canvas canvas,
    Size size, {
    required double start,
    required double sweep,
  }) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    canvas.drawArc(rect, start, sweep, false, paint..color = color);
  }

  void _dots(Canvas canvas, Size size, double t) {
    final radius = size.width / 8;
    final gap = (size.width - radius * 6) / 2;
    final paint = Paint()..color = color;
    for (var i = 0; i < 3; i++) {
      final phase = (t - i * 0.16) % 1;
      // 0..0.4 grows, 0.4..0.8 shrinks, then rests small.
      final grow = phase < 0.4
          ? phase / 0.4
          : phase < 0.8
          ? 1 - (phase - 0.4) / 0.4
          : 0.0;
      final scale = 0.45 + 0.55 * grow;
      paint.color = color.withValues(alpha: 0.5 + 0.5 * grow);
      canvas.drawCircle(
        Offset(radius + i * (radius * 2 + gap), size.height / 2),
        radius * scale,
        paint,
      );
    }
  }

  void _pulse(Canvas canvas, Size size, double t) {
    final center = size.center(Offset.zero);
    final full = size.shortestSide / 2;
    canvas.drawCircle(
      center,
      full * (0.3 + 0.7 * t),
      Paint()..color = color.withValues(alpha: 0.7 * (1 - t)),
    );
    canvas.drawCircle(center, full * 0.4, Paint()..color = color);
  }

  void _bar(Canvas canvas, Size size, double t) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    final width = size.width * 0.4;
    final left = -width + (size.width + width) * t;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & size, radius));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, width, size.height),
        radius,
      ),
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoaderPainter old) =>
      old.shape != shape ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke;
}
