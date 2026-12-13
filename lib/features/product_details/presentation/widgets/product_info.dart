import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/app_currency.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/entities/product_details.dart';
import '../../domain/entities/product_variant.dart';
import 'product_tabs_section.dart';
import 'variant_selector.dart';

/// From this many pieces down the page says how few are left.
const int _lowStock = 5;

/// Everything under the pictures, as cards: what it is and what it costs, the
/// versions to choose from, then the tabs the dashboard set.
class ProductInfo extends StatelessWidget {
  const ProductInfo({
    super.key,
    required this.product,
    required this.onOpenCategory,
    required this.onSelectVariant,
  });

  final ProductDetails product;
  final VoidCallback onOpenCategory;
  final ValueChanged<ProductVariant> onSelectVariant;

  @override
  Widget build(BuildContext context) {
    final choices = product.variantChoices;
    return Padding(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Card(
            child: _Summary(product: product, onOpenCategory: onOpenCategory),
          ),
          if (choices.isNotEmpty) ...[
            SizedBox(height: 12.h),
            _Card(
              child: VariantSelector(
                groups: choices,
                onSelect: onSelectVariant,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          _Card(
            // Another product starts on its first tab again.
            child: ProductTabsSection(
              key: ValueKey('tabs-${product.name}'),
              product: product,
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.r),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12.r),
    ),
    child: child,
  );
}

/// Category and brand, name, rating, price with its discount, and how many
/// are left.
class _Summary extends StatelessWidget {
  const _Summary({required this.product, required this.onOpenCategory});

  final ProductDetails product;
  final VoidCallback onOpenCategory;

  @override
  Widget build(BuildContext context) {
    String money(double v) => AppCurrency.format(context, v.toStringAsFixed(2));
    String t(String key, [Map<String, String>? args]) =>
        'product_details.$key'.tr(context: context, namedArgs: args);
    final old = product.oldPrice;
    final grey = AppTextStyles.textSmRegular.copyWith(
      color: AppColors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: InkWell(
                  key: const ValueKey('product-category'),
                  onTap: onOpenCategory,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          product.categoryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.textSmRegular.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      // Material mirrors this icon in RTL, so it points to the
                      // end edge in both languages (left in Arabic).
                      Icon(
                        Icons.chevron_right,
                        size: 18.r,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (product.brandName case final brand?) ...[
              SizedBox(width: 8.w),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 160.w),
                child: _BrandChip(name: brand, logoUrl: product.brandLogoUrl),
              ),
            ],
          ],
        ),
        SizedBox(height: 8.h),
        Text(
          product.name,
          style: AppTextStyles.textLgBold.copyWith(
            color: AppColors.textDefault,
            fontSize: 20.sp,
            height: 28 / 20,
          ),
        ),
        if (product.reviewsCount > 0) ...[
          SizedBox(height: 6.h),
          Row(
            key: const ValueKey('product-rating'),
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  product.rating >= i
                      ? Icons.star_rounded
                      : product.rating >= i - 0.5
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded,
                  size: 18.r,
                  color: const Color(0xFFF79009),
                ),
              SizedBox(width: 6.w),
              Text(
                product.rating.toStringAsFixed(1),
                style: AppTextStyles.textSmBold.copyWith(
                  color: AppColors.textDefault,
                ),
              ),
              SizedBox(width: 4.w),
              Text(
                t('reviews', {'count': '${product.reviewsCount}'}),
                style: grey,
              ),
            ],
          ),
        ],
        SizedBox(height: 12.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 4.h,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              money(product.finalPrice),
              style: AppTextStyles.displayXsBold.copyWith(
                color: AppColors.primary,
              ),
            ),
            if (old != null)
              Text(
                money(old),
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            if (product.discountPercent > 0)
              _Tag(
                key: const ValueKey('product-discount'),
                text: t('discount', {'percent': '${product.discountPercent}'}),
                color: AppColors.error,
              ),
          ],
        ),
        if (product.offerName case final offer?) ...[
          SizedBox(height: 8.h),
          _Tag(
            key: const ValueKey('product-offer'),
            text: offer,
            color: AppColors.primary,
            icon: Icons.local_offer_outlined,
          ),
        ],
        if (product.inStock && product.stock <= _lowStock) ...[
          SizedBox(height: 8.h),
          Text(
            t('low_stock', {'count': '${product.stock}'}),
            style: AppTextStyles.textSmBold.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({super.key, required this.text, required this.color, this.icon});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(6.r),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14.r, color: color),
          SizedBox(width: 4.w),
        ],
        Flexible(
          child: Text(
            text,
            style: AppTextStyles.textSmBold.copyWith(color: color),
          ),
        ),
      ],
    ),
  );
}

class _BrandChip extends StatelessWidget {
  const _BrandChip({required this.name, required this.logoUrl});

  final String name;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('product-brand'),
    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(20.r),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (logoUrl != null) ...[
          ClipOval(
            child: SizedBox.square(
              dimension: 20.r,
              child: AppNetworkImage(url: logoUrl),
            ),
          ),
          SizedBox(width: 6.w),
        ],
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.textSmBold.copyWith(
              color: AppColors.textDefault,
            ),
          ),
        ),
      ],
    ),
  );
}
