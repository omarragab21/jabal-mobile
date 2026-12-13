import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/entities/order.dart';
import '../status_style.dart';

/// The green "delivery card" of an order still on its way, shown on the
/// home page: the first product's picture, the store, the status and the
/// order number.
class ActiveOrderCard extends StatelessWidget {
  const ActiveOrderCard({super.key, required this.order, this.onTap});

  final Order order;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8.r);
    return Material(
      color: AppColors.primary,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(8.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _Cover(url: order.coverImageUrl),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'orders.active.store_name'.tr(context: context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.textSmRegular.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  // The status is read in full and the store name gives way;
                  // on a very narrow card the status shrinks a little
                  // rather than being cut.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 190.w),
                    child: _StatusBadge(order: order),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                'orders.active.order_number'.tr(context: context),
                style: AppTextStyles.textXsRegular.copyWith(
                  color: AppColors.white.withValues(alpha: 0.5),
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                order.number,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.textLgBold.copyWith(
                  fontSize: 20.sp,
                  height: 30 / 20,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(8.r);
    return Container(
      width: 44.r,
      height: 44.r,
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: AppNetworkImage(url: url, placeholderColor: AppColors.white),
      ),
    );
  }
}

/// Status pill (`● قيد التجهيز`) in the status colours of "my orders".
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final style = OrderStatusStyle.of(order.status);
    return Container(
      height: 32.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10.r,
            height: 10.r,
            decoration: BoxDecoration(
              color: style.foreground,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                order.status.labelKey.tr(context: context),
                maxLines: 1,
                softWrap: false,
                style: AppTextStyles.textSmRegular.copyWith(
                  color: style.foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
