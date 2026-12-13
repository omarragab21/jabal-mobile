import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_confirm_dialog.dart';
import '../../../../core/widgets/app_menu_row.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../cubit/account_cubit.dart';
import '../cubit/account_state.dart';

/// What each row of the account menu does. Every entry opens a page over the
/// tabs, so the account page itself stays free of any feature's details.
class AccountActions {
  const AccountActions({
    required this.openPersonalInfo,
    required this.openAddresses,
    required this.openFavorites,
    required this.openSupport,
    required this.openPolicies,
    required this.openCommunity,
    required this.openAbout,
    required this.shareApp,
    required this.readVersion,
    required this.openSettings,
  });

  final Future<void> Function(BuildContext context) openPersonalInfo;
  final Future<void> Function(BuildContext context) openAddresses;
  final Future<void> Function(BuildContext context) openFavorites;
  final Future<void> Function(BuildContext context) openSupport;
  final Future<void> Function(BuildContext context) openPolicies;
  final Future<void> Function(BuildContext context) openCommunity;
  final Future<void> Function(BuildContext context) openAbout;
  final Future<void> Function(BuildContext context) shareApp;

  /// The app version shown under the logout button.
  final Future<String> Function() readVersion;
  final Future<void> Function(BuildContext context) openSettings;
}

/// The account tab: the menu.
class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.actions,
    this.isGuest = false,
    this.requireSignIn,
  });

  final AccountActions actions;

  /// Browsing without an account: the rows that need one ask to log in first,
  /// and a login button takes the place of logout.
  final bool isGuest;

  /// True when signed in; otherwise shows the "log in first" dialog.
  final Future<bool> Function(BuildContext context)? requireSignIn;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'account.$key'.tr(context: context);
    final cubit = context.read<AccountCubit>();

    /// Opens a page, then refreshes the name shown above (it may have changed).
    Future<void> open(Future<void> Function(BuildContext) action) async {
      await action(context);
      await cubit.load();
    }

    /// Same, for a row that needs an account.
    Future<void> openSignedIn(
      Future<void> Function(BuildContext) action,
    ) async {
      final gate = requireSignIn;
      if (gate != null && !await gate(context)) return;
      if (context.mounted) await open(action);
    }

    return BlocListener<AccountCubit, AccountState>(
      listenWhen: (p, c) => !p.loggedOut && c.loggedOut,
      listener: (context, _) => Navigator.of(
        context,
      ).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false),
      child: BlocBuilder<AccountCubit, AccountState>(
        builder: (context, state) => ColoredBox(
          color: AppColors.white,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                AppPageHeader(
                  title: 'nav.account'.tr(context: context),
                  showBack: false,
                  trailing: Semantics(
                    button: true,
                    label: 'settings.title'.tr(context: context),
                    child: InkResponse(
                      key: const ValueKey('open-settings'),
                      onTap: () => open(actions.openSettings),
                      radius: 24.r,
                      child: Padding(
                        padding: EdgeInsets.all(4.r),
                        child: SvgPicture.asset(
                          'assets/icons/account/settings.svg',
                          width: 24.r,
                          height: 24.r,
                          colorFilter: const ColorFilter.mode(
                            AppColors.textDefault,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(bottom: 24.h),
                    children: [
                      AppMenuRow(
                        key: const ValueKey('menu-personal-info'),
                        iconAsset: 'assets/icons/account/profile.svg',
                        label: t('personal_info'),
                        onTap: () => openSignedIn(actions.openPersonalInfo),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-addresses'),
                        iconAsset: 'assets/icons/account/addresses.svg',
                        label: t('addresses'),
                        onTap: () => openSignedIn(actions.openAddresses),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-favorites'),
                        leading: const Icon(Icons.favorite_border, size: 24),
                        label: t('favorites'),
                        onTap: () => openSignedIn(actions.openFavorites),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-support'),
                        iconAsset: 'assets/icons/account/support.svg',
                        label: t('support'),
                        onTap: () => open(actions.openSupport),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-policies'),
                        iconAsset: 'assets/icons/account/policy.svg',
                        label: t('policies'),
                        onTap: () => open(actions.openPolicies),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-community'),
                        iconAsset: 'assets/icons/account/community.svg',
                        label: t('community'),
                        onTap: () => open(actions.openCommunity),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-about'),
                        leading: const Icon(Icons.info_outline, size: 24),
                        label: t('about'),
                        onTap: () => open(actions.openAbout),
                      ),
                      AppMenuRow(
                        key: const ValueKey('menu-share'),
                        iconAsset: 'assets/icons/account/share.svg',
                        label: t('share'),
                        showDivider: false,
                        onTap: () => actions.shareApp(context),
                      ),
                      if (isGuest)
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 0),
                          child: AppButton(
                            key: const ValueKey('account-login'),
                            label: 'auth.guest.login_or_register'.tr(
                              context: context,
                            ),
                            onPressed: () => Navigator.of(
                              context,
                            ).pushNamed(AppRoutes.login),
                          ),
                        )
                      else
                        Padding(
                          padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 0),
                          child: SizedBox(
                            height: 44.h,
                            child: OutlinedButton(
                              key: const ValueKey('logout'),
                              onPressed: () async {
                                final sure = await showConfirmDialog(
                                  context,
                                  title: t('logout_title'),
                                  message: t('logout_message'),
                                  confirmLabel: t('logout'),
                                  cancelLabel: t('logout_cancel'),
                                );
                                if (sure) await cubit.logout();
                              },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.white,
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.border),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4.r),
                                ),
                                textStyle: AppTextStyles.textMdRegular,
                              ),
                              child: Text(t('logout')),
                            ),
                          ),
                        ),
                      _VersionText(read: actions.readVersion),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "الإصدار 1.0.0" under the logout button; empty if the version is unknown.
class _VersionText extends StatefulWidget {
  const _VersionText({required this.read});

  final Future<String> Function() read;

  @override
  State<_VersionText> createState() => _VersionTextState();
}

class _VersionTextState extends State<_VersionText> {
  String? _version;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      // "1.0.0 (1)": the build number is not shown.
      final version = (await widget.read()).split(' ').first;
      if (mounted) setState(() => _version = version);
    } catch (_) {
      // no version to show
    }
  }

  @override
  Widget build(BuildContext context) {
    final version = _version;
    return Padding(
      padding: EdgeInsets.only(top: 13.h),
      child: SizedBox(
        height: 20.h,
        child: version == null
            ? null
            : Text(
                '${'legal.version'.tr(context: context)} $version',
                key: const ValueKey('app-version'),
                textAlign: TextAlign.center,
                style: AppTextStyles.textSmRegular.copyWith(
                  color: AppColors.textLabel,
                ),
              ),
      ),
    );
  }
}
