import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// How the order is paid: cash on delivery, the one way the store accepts
/// from the app.
class PaymentMethodsContent extends StatelessWidget {
  const PaymentMethodsContent({super.key});

  @override
  Widget build(BuildContext context) {
    final label = 'checkout.cash'.tr(context: context);
    return Semantics(
      key: const ValueKey('method-cash'),
      selected: true,
      label: label,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Row(
          children: [
            Icon(
              Icons.radio_button_checked,
              size: 24.r,
              color: AppColors.primary,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textLabel,
                ),
              ),
            ),
            Icon(
              Icons.payments_outlined,
              size: 24.r,
              color: AppColors.textDefault,
            ),
          ],
        ),
      ),
    );
  }
}
