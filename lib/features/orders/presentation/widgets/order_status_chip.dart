import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/order_status.dart';
import '../status_style.dart';

/// Pill with a coloured dot and the status name.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status, this.solid = false});

  final OrderStatus status;

  /// Filled with the status colour and white text (the details page badge).
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final style = OrderStatusStyle.of(status);
    if (solid) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: style.foreground,
          borderRadius: BorderRadius.circular(100.r),
        ),
        child: Text(
          status.labelKey.tr(context: context),
          style: AppTextStyles.textSmRegular.copyWith(color: Colors.white),
        ),
      );
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(100.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8.r,
            height: 8.r,
            decoration: BoxDecoration(
              color: style.foreground,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            status.labelKey.tr(context: context),
            style: AppTextStyles.textSmRegular.copyWith(
              color: style.foreground,
            ),
          ),
        ],
      ),
    );
  }
}
