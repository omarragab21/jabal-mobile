import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../../core/appearance/app_appearance.dart';
import '../../../../../core/appearance/app_loader.dart';
import '../../../../../core/appearance/appearance_scope.dart';
import '../../../../../core/appearance/splash_logo_image.dart';
import '../../../../../core/router/app_routes.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../cubit/splash_cubit.dart';
import '../cubit/splash_state.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) {
        if (state case SplashNavigate(:final destination)) {
          Navigator.of(context).pushReplacementNamed(switch (destination) {
            SplashDestination.onboarding => AppRoutes.onboarding,
            SplashDestination.home => AppRoutes.gate,
          });
        }
      },
      child: const _SplashView(),
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    // Colours and texts from the dashboard (Mobile settings > Splash screen);
    // anything not set keeps the design's look and the translations.
    final look = AppearanceScope.of(context);
    final code = context.locale.languageCode;
    return Scaffold(
      backgroundColor: look.splashBackground,
      body: SafeArea(
        child: Stack(
          children: [
            const Center(child: _CenterBrand()),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: 14.h),
                child: Text(
                  AppAppearance.textIn(look.splashFooter, code) ??
                      'splash.footer'.tr(context: context),
                  key: const ValueKey('splash-footer'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textSmRegular.copyWith(
                    color: look.splashText,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterBrand extends StatelessWidget {
  const _CenterBrand();

  @override
  Widget build(BuildContext context) {
    final look = AppearanceScope.of(context);
    final code = context.locale.languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 96.w,
          height: 96.h,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: look.splashLogoBackground,
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: Color(0x1F000000), // rgba(0,0,0,0.12)
                offset: Offset(0, 8),
                blurRadius: 8.r,
              ),
            ],
          ),
          child: switch (look.splashLogoUrl) {
            final url? => SizedBox(
              width: 96.w * look.splashLogoScale,
              height: 96.h * look.splashLogoScale,
              child: SplashLogoImage(url: url),
            ),
            null => const _AppIcon(),
          },
        ),
        SizedBox(height: 16.h),
        Text(
          AppAppearance.textIn(look.splashTitle, code) ??
              'splash.title'.tr(context: context),
          key: const ValueKey('splash-title'),
          textAlign: TextAlign.center,
          style: AppTextStyles.displaySmBold.copyWith(color: look.splashText),
        ),
        SizedBox(height: 4.h),
        Text(
          AppAppearance.textIn(look.splashTagline, code) ??
              'splash.tagline'.tr(context: context),
          key: const ValueKey('splash-tagline'),
          textAlign: TextAlign.center,
          style: AppTextStyles.textSmRegular.copyWith(color: look.splashText),
        ),
        if (look.splashShowLoader) ...[
          SizedBox(height: 28.h),
          AppLoader(
            key: const ValueKey('splash-loader'),
            size: 28,
            color: look.splashText,
            track: look.splashText.withValues(alpha: 0.3),
          ),
        ],
      ],
    );
  }
}

/// The icon bundled with the app, shown when the dashboard set none.
class _AppIcon extends StatelessWidget {
  const _AppIcon();

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/splash_logo.svg',
    key: const ValueKey('splash-logo-default'),
    width: 43.w,
    height: 39.h,
  );
}
