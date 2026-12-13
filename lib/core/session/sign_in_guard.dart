import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../router/app_routes.dart';
import '../storage/local_storage.dart';
import '../storage/storage_keys.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_button.dart';

/// Guest browsing: someone without an account can look around (products,
/// search, categories, the cart), but anything the server answers only for a
/// signed-in customer (checkout, orders, favourites, addresses, profile)
/// asks them to log in or register first.
class SignInGuard {
  SignInGuard(this._storage);

  final LocalStorage _storage;

  /// A token is saved: the customer is signed in.
  bool get isSignedIn {
    final token = _storage.getString(StorageKeys.authToken);
    return token != null && token.isNotEmpty;
  }

  bool get isGuest => !isSignedIn;

  /// The person chose "continue as guest": next launches open the app
  /// directly instead of the login page.
  bool get guestChosen => _storage.getBool(StorageKeys.guestMode) ?? false;

  Future<void> chooseGuest() => _storage.setBool(StorageKeys.guestMode, true);

  /// Signed in (or out): the guest choice no longer applies.
  Future<void> forgetGuest() => _storage.remove(StorageKeys.guestMode);

  /// True when signed in. Otherwise shows the "log in first" dialog (which
  /// can open login or register) and returns false: the action stops.
  Future<bool> require(BuildContext context) async {
    if (isSignedIn) return true;
    await showLoginRequiredDialog(context);
    return false;
  }
}

/// "You need to log in first": log in, create an account, or stay a guest.
Future<void> showLoginRequiredDialog(BuildContext context) async {
  final navigator = Navigator.of(context);
  String t(String key) => 'auth.guest.$key'.tr(context: context);
  final route = await showDialog<String>(
    context: context,
    barrierColor: AppColors.overlay.withValues(alpha: 0.5),
    builder: (ctx) => Center(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          key: const ValueKey('login-required-dialog'),
          width: 320.w,
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('required_title'),
                textAlign: TextAlign.center,
                style: AppTextStyles.textLgBold.copyWith(
                  color: AppColors.textDisplay,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                t('required_message'),
                textAlign: TextAlign.center,
                style: AppTextStyles.textSmRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: 20.h),
              AppButton(
                key: const ValueKey('guest-dialog-login'),
                label: 'auth.login.button'.tr(context: ctx),
                height: 40,
                onPressed: () => Navigator.of(ctx).pop(AppRoutes.login),
              ),
              SizedBox(height: 8.h),
              AppButton(
                key: const ValueKey('guest-dialog-register'),
                label: 'auth.login.create_account'.tr(context: ctx),
                height: 40,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(ctx).pop(AppRoutes.register),
              ),
              SizedBox(height: 4.h),
              TextButton(
                key: const ValueKey('guest-dialog-cancel'),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  t('not_now'),
                  style: AppTextStyles.textSmRegular.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (route != null) await navigator.pushNamed(route);
}
