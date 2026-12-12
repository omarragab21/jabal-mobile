import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../domain/entities/offer.dart';
import '../../domain/entities/product.dart';
import '../widgets/offer_card.dart';

/// One offer: what it gives, until when, and its products.
class OfferPage extends StatelessWidget {
  const OfferPage({super.key, required this.offer, required this.productCard});

  final Offer offer;

  /// The app's product card (it opens the product and adds to the cart).
  final Widget Function(BuildContext context, Product product) productCard;

  @override
  Widget build(BuildContext context) {
    final secondary = AppTextStyles.textSmRegular.copyWith(
      color: AppColors.textSecondary,
    );
    return AppSubPage(
      title: offer.name,
      body: ListView(
        padding: EdgeInsets.all(16.r),
        children: [
          if (offer.imageUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: AppNetworkImage(url: offer.imageUrl!),
              ),
            ),
            SizedBox(height: 16.h),
          ],
          OfferBadge(offer: offer),
          if (offer.description.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(offer.description, style: AppTextStyles.textMdRegular),
          ],
          if (offer.endDate.isNotEmpty) ...[
            SizedBox(height: 4.h),
            Text(
              'home.offer_until'.tr(context: context, args: [offer.endDate]),
              style: secondary,
            ),
          ],
          SizedBox(height: 16.h),
          if (offer.products.isEmpty)
            Text('home.offer_empty'.tr(context: context), style: secondary)
          else
            // Two columns, as the category and search grids.
            for (var i = 0; i < offer.products.length; i += 2)
              Padding(
                padding: EdgeInsets.only(bottom: 16.h),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: productCard(context, offer.products[i])),
                    SizedBox(width: 24.w),
                    Expanded(
                      child: i + 1 < offer.products.length
                          ? productCard(context, offer.products[i + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
