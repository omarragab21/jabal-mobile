import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/app_loader.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/presentation/auth_messages.dart';
import '../../domain/services/promo_refusal.dart';
import '../cubit/checkout_cubit.dart';

/// The discount code box: the field with its "apply" tab at the end, and a
/// line under it saying whether the code worked.
class PromoCodeContent extends StatefulWidget {
  const PromoCodeContent({
    super.key,
    required this.state,
    required this.onChanged,
    required this.onApply,
  });

  final CheckoutState state;
  final ValueChanged<String> onChanged;
  final VoidCallback onApply;

  @override
  State<PromoCodeContent> createState() => _PromoCodeContentState();
}

class _PromoCodeContentState extends State<PromoCodeContent> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'checkout.$key'.tr(context: context);
    final state = widget.state;
    final invalid = state.promoStatus == PromoStatus.invalid;
    final applied = state.promoStatus == PromoStatus.applied;
    final failure = state.promoStatus == PromoStatus.failed
        ? state.failure
        : null;
    final borderColor = invalid ? AppColors.error : AppColors.border;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 48.h,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(4.r),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('promo-field'),
                  controller: _controller,
                  onChanged: widget.onChanged,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => widget.onApply(),
                  style: AppTextStyles.textMdRegular.copyWith(
                    color: AppColors.textDefault,
                  ),
                  decoration: InputDecoration(
                    hintText: t('promo_hint'),
                    hintStyle: AppTextStyles.textMdRegular.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16.w),
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('promo-apply'),
                onTap: state.canApplyPromo ? widget.onApply : null,
                child: Container(
                  alignment: Alignment.center,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  height: double.infinity,
                  color: state.canApplyPromo || applied
                      ? AppColors.primary
                      : AppColors.buttonSecondary,
                  child: state.promoStatus == PromoStatus.applying
                      ? SizedBox(
                          width: 18.r,
                          height: 18.r,
                          child: AppLoader(
                            size: 18,
                            color: AppColors.white,
                            track: AppColors.white.withValues(alpha: 0.3),
                          ),
                        )
                      : Text(
                          t('apply'),
                          style: AppTextStyles.textMdRegular.copyWith(
                            color: state.canApplyPromo || applied
                                ? AppColors.white
                                : AppColors.textLabel,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (failure != null) ...[
          SizedBox(height: 8.h),
          Text(
            AuthMessages.failureText(context, failure),
            key: const ValueKey('promo-failed'),
            style: AppTextStyles.textSmRegular.copyWith(color: AppColors.error),
          ),
        ],
        if (applied || invalid) ...[
          SizedBox(height: 8.h),
          Text(
            applied
                ? t('promo_applied')
                : _refusalText(context, state.failure?.message ?? ''),
            key: ValueKey(applied ? 'promo-applied' : 'promo-invalid'),
            style: AppTextStyles.textSmRegular.copyWith(
              color: applied ? const Color(0xFF219F21) : AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}

/// Why the code was refused, in the app's language.
String _refusalText(BuildContext context, String message) {
  final refusal = PromoRefusal.parse(message);
  String t(String key, [Map<String, String>? args]) =>
      'checkout.$key'.tr(context: context, namedArgs: args);
  switch (refusal.reason) {
    case PromoRefusalReason.minimumOrder:
      return t('promo_minimum', {'amount': refusal.amount ?? ''});
    case PromoRefusalReason.expired:
      return t('promo_expired');
    case PromoRefusalReason.usageLimit:
      return t('promo_used_up');
    case PromoRefusalReason.customerUsageLimit:
      return t('promo_customer_limit');
    case PromoRefusalReason.notWithOffers:
      return t('promo_no_offers');
    case PromoRefusalReason.invalid:
      return t('promo_invalid');
    case PromoRefusalReason.other:
      // The server's own words, when they are in the app's language.
      final arabic = RegExp(r'[؀-ۿ]').hasMatch(message);
      return arabic == (context.locale.languageCode == 'ar')
          ? message
          : t('promo_invalid');
  }
}
