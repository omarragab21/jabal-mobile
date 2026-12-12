import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/social_provider.dart';

/// "or" and the third-party sign-ins, styled as on the website, with its logos:
/// Google on Android and iOS, Apple on iOS (on Android it would need an Apple
/// Service ID). Nothing elsewhere.
class SocialLoginButtons extends StatelessWidget {
  const SocialLoginButtons({super.key, required this.onSelected});

  /// Null while a sign-in is running.
  final ValueChanged<SocialProvider>? onSelected;

  @override
  Widget build(BuildContext context) {
    final providers = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => const [SocialProvider.google, SocialProvider.apple],
      TargetPlatform.android => const [SocialProvider.google],
      _ => const <SocialProvider>[],
    };
    if (kIsWeb || providers.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: Row(
            children: [
              const Expanded(child: Divider(color: AppColors.border)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                child: Text(
                  'auth.login.or'.tr(context: context),
                  style: AppTextStyles.textMdRegular,
                ),
              ),
              const Expanded(child: Divider(color: AppColors.border)),
            ],
          ),
        ),
        for (final provider in providers)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: _button(context, provider),
          ),
      ],
    );
  }

  Widget _button(BuildContext context, SocialProvider provider) {
    final dark = provider == SocialProvider.apple;
    return SizedBox(
      width: double.infinity,
      height: 48.h,
      child: OutlinedButton(
        key: ValueKey('login-${provider.name}'),
        onPressed: onSelected == null ? null : () => onSelected!(provider),
        style: OutlinedButton.styleFrom(
          backgroundColor: dark ? Colors.black : AppColors.white,
          foregroundColor: dark ? AppColors.white : AppColors.textDefault,
          side: BorderSide(color: dark ? Colors.black : AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.r),
          ),
          textStyle: AppTextStyles.textMdRegular.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/icons/account/${provider.name}.svg',
              width: 20.r,
              height: 20.r,
            ),
            SizedBox(width: 10.w),
            Flexible(
              child: Text('auth.login.${provider.name}'.tr(context: context)),
            ),
          ],
        ),
      ),
    );
  }
}
