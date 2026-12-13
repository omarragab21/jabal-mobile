import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../appearance/app_appearance.dart';
import '../appearance/app_loader.dart';
import '../appearance/appearance_scope.dart';
import '../theme/app_text_styles.dart';

/// Full-screen dim layer with the loading indicator, both as the dashboard
/// set them (Mobile settings > Loading screen; by default 70% #161616 and the
/// design's 44pt green arc). [label] wins over the dashboard's text.
class LoadingOverlay extends StatelessWidget {
  const LoadingOverlay({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final look = AppearanceScope.of(context);
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ar';
    final text = label ?? AppAppearance.textIn(look.loaderText, code);
    return ColoredBox(
      color: look.overlayColor.withValues(alpha: look.overlayOpacity),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSpinner(),
            if (text != null) ...[
              SizedBox(height: 16.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textLgBold.copyWith(color: Colors.white),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The loading indicator in the dashboard's shape, colours and size.
class AppSpinner extends StatelessWidget {
  const AppSpinner({super.key});

  @override
  Widget build(BuildContext context) => const AppLoader();
}
