import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/app_currency.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/checkout_entities.dart';

/// What can be explained with a tap on a row's chevron.
enum PriceInfo { discount, vat, shipping }

/// The payment summary, row for row as on the website: subtotal, then the
/// discount row (only with a code), the VAT and shipping rows (always shown,
/// even at zero) and the total. Rows with a chevron explain themselves on tap.
class PriceSummaryContent extends StatelessWidget {
  const PriceSummaryContent({
    super.key,
    required this.pricing,
    required this.onInfo,
  });

  final CheckoutPricing pricing;
  final ValueChanged<PriceInfo> onInfo;

  /// 15, 5.5 (no trailing ".0").
  static String rate(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();

  /// "ضريبة القيمة المضافة (15٪)" / "VAT (15%)".
  static String vatLabel(BuildContext context, double taxRate) => taxRate > 0
      ? 'checkout.vat_label'.tr(
          context: context,
          namedArgs: {'rate': rate(taxRate)},
        )
      : 'checkout.vat_title'.tr(context: context);

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'checkout.$key'.tr(context: context);
    String money(double v) => AppCurrency.format(context, v.toStringAsFixed(2));
    return Column(
      children: [
        _Row(label: t('subtotal'), value: money(pricing.subtotal)),
        if (pricing.offerSaving > 0.004)
          _Row(
            key: const ValueKey('price-offer'),
            label: t('offer_discount'),
            value: '- ${money(pricing.offerSaving)}',
          ),
        if (pricing.promoDiscount > 0.004)
          _Row(
            key: const ValueKey('price-discounts'),
            label: t('discount'),
            value: '- ${money(pricing.promoDiscount)}',
            onInfo: () => onInfo(PriceInfo.discount),
          ),
        _Row(
          key: const ValueKey('price-tax'),
          label: vatLabel(context, pricing.taxRate),
          value: money(pricing.tax),
          onInfo: () => onInfo(PriceInfo.vat),
        ),
        _Row(
          key: const ValueKey('price-delivery'),
          label: t('shipping_fees'),
          value: money(pricing.deliveryFee),
          onInfo: () => onInfo(PriceInfo.shipping),
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: const Divider(height: 1, color: AppColors.cardBorder),
        ),
        _Row(
          key: const ValueKey('price-total'),
          label: t('total'),
          value: money(pricing.total),
          bold: true,
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.label,
    required this.value,
    this.bold = false,
    this.onInfo,
  });

  final String label;
  final String value;
  final bool bold;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final style =
        (bold ? AppTextStyles.textMdBold : AppTextStyles.textMdRegular)
            .copyWith(color: AppColors.textDefault);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onInfo,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: Text(label, style: style)),
                  if (onInfo != null) ...[
                    SizedBox(width: 4.w),
                    Icon(
                      Icons.keyboard_arrow_down,
                      size: 20.r,
                      color: AppColors.textDefault,
                    ),
                  ],
                ],
              ),
            ),
          ),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// The amount to pay, pinned above "confirm order" so it is read without
/// scrolling to the payment summary.
class CheckoutTotalBar extends StatelessWidget {
  const CheckoutTotalBar({super.key, required this.pricing});

  final CheckoutPricing pricing;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.textLgBold.copyWith(
      color: AppColors.textDefault,
    );
    return Row(
      key: const ValueKey('checkout-total-bar'),
      children: [
        Expanded(
          child: Text('checkout.total'.tr(context: context), style: style),
        ),
        Text(
          AppCurrency.format(context, pricing.total.toStringAsFixed(2)),
          style: style,
        ),
      ],
    );
  }
}
