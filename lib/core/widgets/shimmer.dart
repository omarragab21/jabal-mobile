import 'package:flutter/material.dart';

import '../appearance/appearance_scope.dart';
import '../theme/app_colors.dart';

/// Sweeps a soft highlight across [child] (use [ShimmerBox]es as children).
/// Everything the child paints takes the shimmer colours; the shape comes from
/// the child. With "reduce motion" on, it stays still.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  /// Tests switch the sweep off so `pumpAndSettle` can finish while pictures
  /// that never load are still showing their placeholder.
  @visibleForTesting
  static bool animate = true;

  /// The built-in colours (the dashboard can change them).
  static const Color base = AppColors.neutral200;
  static const Color highlight = Color(0xFFF6F7F9);

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still =
        !Shimmer.animate ||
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
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // The colours the dashboard set (Mobile settings > Loading screen).
    final look = AppearanceScope.of(context);
    final colors = [
      look.skeletonBase,
      look.skeletonHighlight,
      look.skeletonBase,
    ];
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (rect) {
              // The highlight travels from one side to the other, in reading
              // direction.
              final t = (rtl ? 1 - _c.value : _c.value) * 3 - 1;
              return LinearGradient(
                colors: colors,
                stops: const [0.35, 0.5, 0.65],
                begin: Alignment(-1 + t * 2, -0.3),
                end: Alignment(1 + t * 2, 0.3),
              ).createShader(rect);
            },
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A rounded placeholder block. Put it inside a [Shimmer].
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
    this.circle = false,
  });

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
    width: circle ? height : width,
    height: height,
    decoration: BoxDecoration(
      color: AppColors.white,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(radius),
    ),
  );
}

/// A few text lines; the last one is shorter.
class ShimmerLines extends StatelessWidget {
  const ShimmerLines({super.key, this.lines = 3, this.lineHeight = 12});

  final int lines;
  final double lineHeight;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < lines; i++) ...[
        if (i > 0) const SizedBox(height: 8),
        FractionallySizedBox(
          widthFactor: i == lines - 1 && lines > 1 ? 0.6 : 1,
          child: ShimmerBox(height: lineHeight),
        ),
      ],
    ],
  );
}

/// A single shimmering line for inline use (an address being looked up).
class ShimmerLine extends StatelessWidget {
  const ShimmerLine({super.key, this.width = 140, this.height = 12});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: ShimmerBox(width: width, height: height),
  );
}

/// Two product cards per row (picture, name, price, button).
class SkeletonProductGrid extends StatelessWidget {
  const SkeletonProductGrid({
    super.key,
    this.rows = 2,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    this.scrollable = false,
  });

  final int rows;
  final EdgeInsets padding;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final grid = Padding(
      padding: padding,
      child: Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) const SizedBox(height: 20),
            const Row(
              children: [
                Expanded(child: _ProductCardSkeleton()),
                SizedBox(width: 12),
                Expanded(child: _ProductCardSkeleton()),
              ],
            ),
          ],
        ],
      ),
    );
    return Shimmer(
      child: scrollable
          ? SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: grid,
            )
          : grid,
    );
  }
}

class _ProductCardSkeleton extends StatelessWidget {
  const _ProductCardSkeleton();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      AspectRatio(
        aspectRatio: 1,
        child: ShimmerBox(height: double.infinity, radius: 16),
      ),
      SizedBox(height: 10),
      ShimmerBox(width: 90, height: 10),
      SizedBox(height: 8),
      ShimmerBox(height: 14),
      SizedBox(height: 6),
      ShimmerBox(width: 110, height: 14),
      SizedBox(height: 12),
      ShimmerBox(width: 70, height: 14),
      SizedBox(height: 10),
      ShimmerBox(width: 96, height: 34, radius: 8),
    ],
  );
}

/// A list of rows: a thumbnail and two or three text lines.
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    this.rows = 5,
    this.thumbnail = 72,
    this.lines = 3,
    this.padding = const EdgeInsets.all(16),
    this.card = false,
  });

  final int rows;
  final double thumbnail;
  final int lines;
  final EdgeInsets padding;

  /// Draw each row on a white card (orders, addresses).
  final bool card;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      child: Column(
        children: [
          for (var i = 0; i < rows; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _Row(thumbnail: thumbnail, lines: lines, card: card),
          ],
        ],
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.thumbnail,
    required this.lines,
    required this.card,
  });

  final double thumbnail;
  final int lines;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (thumbnail > 0) ...[
          ShimmerBox(width: thumbnail, height: thumbnail, radius: 12),
          const SizedBox(width: 12),
        ],
        Expanded(child: ShimmerLines(lines: lines)),
      ],
    );
    if (!card) return row;
    // A placeholder card: the shimmer paints the whole block.
    return ShimmerBox(
      height: thumbnail > 0 ? thumbnail + 28 : 28.0 + lines * 20,
      radius: 16,
    );
  }
}

/// A big picture on top, then title, price and text (product / order details).
class SkeletonDetails extends StatelessWidget {
  const SkeletonDetails({super.key, this.imageHeight = 280});

  final double imageHeight;

  @override
  Widget build(BuildContext context) => Shimmer(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(height: imageHeight, width: double.infinity, radius: 16),
          const SizedBox(height: 20),
          const ShimmerBox(width: 120, height: 12),
          const SizedBox(height: 12),
          const ShimmerLines(lines: 2, lineHeight: 18),
          const SizedBox(height: 16),
          const ShimmerBox(width: 100, height: 22),
          const SizedBox(height: 24),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 40, radius: 20)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 40, radius: 20)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 40, radius: 20)),
            ],
          ),
          const SizedBox(height: 28),
          const ShimmerLines(lines: 5),
        ],
      ),
    ),
  );
}

/// The home page while it loads: search-like bar, banner, tiles, a product row.
class SkeletonHome extends StatelessWidget {
  const SkeletonHome({super.key});

  @override
  Widget build(BuildContext context) => Shimmer(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        children: [
          const ShimmerBox(height: 170, width: double.infinity, radius: 16),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 96, radius: 16)),
              SizedBox(width: 12),
              Expanded(child: ShimmerBox(height: 96, radius: 16)),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    children: [
                      AspectRatio(
                        aspectRatio: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: 0.7,
                        child: ShimmerBox(height: 10),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 24),
          const Align(
            alignment: AlignmentDirectional.centerStart,
            child: ShimmerBox(width: 140, height: 18),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: _ProductCardSkeleton()),
              SizedBox(width: 12),
              Expanded(child: _ProductCardSkeleton()),
            ],
          ),
        ],
      ),
    ),
  );
}
