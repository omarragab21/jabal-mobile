import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

/// "By continuing you agree to the terms and privacy policy", with the two
/// links in green. Each link is its own tap target with its own bounds, so
/// the two never overlap (inline text links share one wrapped box).
class TermsFooter extends StatelessWidget {
  const TermsFooter({
    super.key,
    required this.onOpenTerms,
    required this.onOpenPrivacy,
  });

  /// Each link opens its own document.
  final VoidCallback onOpenTerms;
  final VoidCallback onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'checkout.$key'.tr(context: context);
    final base = AppTextStyles.textSmRegular.copyWith(
      color: AppColors.textDefault,
    );
    Widget link(Key key, String label, VoidCallback onTap) => Semantics(
      link: true,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(4.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 4.h),
          child: Text(label, style: base.copyWith(color: AppColors.primary)),
        ),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('${t('terms_prefix')} ', style: base),
        link(const ValueKey('terms-link'), t('terms'), onOpenTerms),
        // "and" stays with the link after it when the line breaks.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(' ${t('and')} ', style: base),
            link(const ValueKey('privacy-link'), t('privacy'), onOpenPrivacy),
          ],
        ),
      ],
    );
  }
}
