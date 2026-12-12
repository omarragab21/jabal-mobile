import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/brand.dart';
import 'brand_tile.dart';
import 'product_section.dart';

/// The home page's brands: a title with an arrow to the whole list and one
/// sideways-scrolling row of logos.
class BrandsRow extends StatelessWidget {
  const BrandsRow({
    super.key,
    required this.title,
    required this.seeAllLabel,
    required this.brands,
    this.onSeeAll,
    this.onOpenBrand,
  });

  final String title;
  final String seeAllLabel;
  final List<Brand> brands;
  final VoidCallback? onSeeAll;
  final ValueChanged<Brand>? onOpenBrand;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: SectionHeader(
            title: title,
            seeAllLabel: seeAllLabel,
            onSeeAll: onSeeAll,
          ),
        ),
        SizedBox(height: 18.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < brands.length; i++) ...[
                if (i > 0) SizedBox(width: 12.w),
                SizedBox(
                  width: 80.w,
                  child: BrandTile(
                    key: ValueKey('brand-${brands[i].id}'),
                    brand: brands[i],
                    onTap: () => onOpenBrand?.call(brands[i]),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
