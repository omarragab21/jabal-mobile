import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

/// An SVG asset drawn in the store's colour: the brand green baked into the
/// file is swapped for [AppColors.primary]; its other colours stay.
class BrandSvg extends StatelessWidget {
  const BrandSvg(this.asset, {super.key, this.width, this.height});

  final String asset;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) => SvgPicture(
    SvgAssetLoader(asset, colorMapper: _BrandColors(AppColors.primary)),
    width: width,
    height: height,
  );
}

class _BrandColors extends ColorMapper {
  const _BrandColors(this.color);

  final Color color;

  /// The greens the icons were drawn with.
  static const _green = Color(0xFF267B00);
  static const _darkGreen = Color(0xFF1B851B);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => color == _green || color == _darkGreen ? this.color : color;

  // The loader is cached by its mapper: another colour is another picture.
  @override
  bool operator ==(Object other) =>
      other is _BrandColors && other.color == color;

  @override
  int get hashCode => color.hashCode;
}
