import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/entities/offer.dart';

/// "Save 20%", "Buy 2 get 1 free", or both.
String offerBadgeText(BuildContext context, Offer offer) {
  String number(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);
  final parts = [
    if (offer.hasDiscount)
      (offer.fixedDiscount ? 'home.offer_amount' : 'home.offer_percent').tr(
        context: context,
        args: [number(offer.discountValue)],
      ),
    if (offer.hasBuyGet)
      'home.offer_buy_get'.tr(
        context: context,
        args: ['${offer.buyQuantity}', '${offer.getQuantity}'],
      ),
  ];
  return parts.isEmpty
      ? 'home.offer_special'.tr(context: context)
      : parts.join(' + ');
}

class OfferBadge extends StatelessWidget {
  const OfferBadge({super.key, required this.offer});

  final Offer offer;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        offerBadgeText(context, offer),
        style: AppTextStyles.textSmRegular.copyWith(color: AppColors.white),
      ),
    ),
  );
}

/// The offers row of the home page.
class OffersRow extends StatelessWidget {
  const OffersRow({
    super.key,
    required this.title,
    required this.offers,
    required this.onOpen,
  });

  final String title;
  final List<Offer> offers;
  final ValueChanged<Offer> onOpen;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: Text(
          title,
          style: AppTextStyles.textMdBold.copyWith(
            color: AppColors.textDefault,
          ),
        ),
      ),
      SizedBox(height: 12.h),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, offer) in offers.indexed) ...[
                if (index > 0) SizedBox(width: 12.w),
                _OfferCard(offer: offer, onTap: () => onOpen(offer)),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.onTap});

  final Offer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260.w,
    child: InkWell(
      key: ValueKey('offer-${offer.id}'),
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.neutral200),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (offer.imageUrl != null)
              SizedBox(
                height: 120.h,
                width: double.infinity,
                child: AppNetworkImage(url: offer.imageUrl!),
              ),
            Padding(
              padding: EdgeInsets.all(12.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    offer.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.textMdBold,
                  ),
                  SizedBox(height: 8.h),
                  OfferBadge(offer: offer),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
