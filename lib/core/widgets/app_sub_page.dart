import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../theme/app_colors.dart';
import 'app_page_header.dart';
import 'loading_overlay.dart';

/// Frame of a page pushed over the tabs: white, with the centred [title]
/// header (back arrow at the start edge) and [body] below it.
class AppSubPage extends StatelessWidget {
  const AppSubPage({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.onBack,
    this.backgroundColor = AppColors.white,
    this.loading = false,
    this.loadingLabel,
    this.bottom,
    this.bottomDivider = false,
  });

  final String title;
  final Widget body;
  final Widget? trailing;
  final VoidCallback? onBack;
  final Color backgroundColor;

  /// Dims the page and shows a spinner (saving, verifying).
  final bool loading;

  /// Text under the spinner while [loading] ("verifying your card").
  final String? loadingLabel;

  /// Pinned under the body (a save button), above the keyboard.
  final Widget? bottom;

  /// A hairline over [bottom], so the list scrolling under it reads as
  /// going on rather than as cut off.
  final bool bottomDivider;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                AppPageHeader(title: title, onBack: onBack, trailing: trailing),
                Expanded(child: body),
                if (bottom != null) ...[
                  if (bottomDivider)
                    const Divider(height: 1, color: AppColors.cardBorder),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16.w,
                      bottomDivider ? 12.h : 0,
                      16.w,
                      16.h,
                    ),
                    child: bottom,
                  ),
                ],
              ],
            ),
          ),
          if (loading)
            Positioned.fill(child: LoadingOverlay(label: loadingLabel)),
        ],
      ),
    );
  }
}
