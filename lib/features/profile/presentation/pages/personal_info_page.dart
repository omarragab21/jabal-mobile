import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../domain/entities/user_profile.dart';
import '../../../auth/presentation/auth_messages.dart';
import '../cubit/profile_cubit.dart';

/// "المعلومات الشخصية": one row per detail, tap a row to change it.
class PersonalInfoPage extends StatelessWidget {
  const PersonalInfoPage({
    super.key,
    required this.onEditName,
    required this.onEditEmail,
    required this.onEditPhone,
    required this.onEditBirthDate,
  });

  /// Each opens its edit page and completes when that page is closed.
  final Future<void> Function(UserProfile profile) onEditName;
  final Future<void> Function(UserProfile profile) onEditEmail;
  final Future<void> Function(UserProfile profile) onEditPhone;
  final Future<void> Function(UserProfile profile) onEditBirthDate;

  @override
  Widget build(BuildContext context) {
    String t(String key) => 'profile.$key'.tr(context: context);
    final cubit = context.read<ProfileCubit>();
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final profile = state.profile;
        Future<void> edit(Future<void> Function(UserProfile) open) async {
          await open(profile!);
          await cubit.reload();
        }

        return AppSubPage(
          title: t('personal_info'),
          body: profile == null
              ? Center(
                  child: state.status == ProfileStatus.failed
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              AuthMessages.failureText(context, state.failure!),
                              textAlign: TextAlign.center,
                              style: AppTextStyles.textMdRegular.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            TextButton(
                              key: const ValueKey('profile-retry'),
                              onPressed: cubit.load,
                              child: Text('home.retry'.tr(context: context)),
                            ),
                          ],
                        )
                      : const CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: cubit.reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (profile.imageUrl != null)
                        Padding(
                          padding: EdgeInsets.only(top: 16.h),
                          child: Center(
                            child: ClipOval(
                              child: SizedBox.square(
                                dimension: 80.r,
                                child: AppNetworkImage(url: profile.imageUrl!),
                              ),
                            ),
                          ),
                        ),
                      InfoRow(
                        icon: 'assets/icons/account/name.svg',
                        label: t('full_name'),
                        value: profile.name,
                        onTap: () => edit(onEditName),
                      ),
                      InfoRow(
                        icon: 'assets/icons/account/email.svg',
                        label: t('email'),
                        value: profile.email,
                        ltrValue: true,
                        onTap: () => edit(onEditEmail),
                      ),
                      InfoRow(
                        icon: 'assets/icons/account/phone.svg',
                        label: t('phone'),
                        value: profile.phone ?? t('not_set'),
                        muted: profile.phone == null,
                        ltrValue: profile.phone != null,
                        onTap: () => edit(onEditPhone),
                      ),
                      InfoRow(
                        key: const ValueKey('birth-date'),
                        icon: 'assets/icons/account/birthday.svg',
                        label: t('birth_date'),
                        value: profile.birthDate == null
                            ? t('not_set')
                            : DateFormat.yMMMMd(
                                context.locale.toLanguageTag(),
                              ).format(profile.birthDate!),
                        muted: profile.birthDate == null,
                        showDivider: false,
                        onTap: () => edit(onEditBirthDate),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// A personal-information row: icon, small label over the value, chevron.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.muted = false,
    this.ltrValue = false,
    this.showDivider = true,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  /// The value is a placeholder ("not set"), drawn grey.
  final bool muted;

  /// The value (a phone, an e-mail) reads left to right in any language.
  final bool ltrValue;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: showDivider
                ? const Border(bottom: BorderSide(color: AppColors.neutral200))
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: Row(
              children: [
                SizedBox(
                  width: 24.r,
                  height: 24.r,
                  child: SvgPicture.asset(
                    icon,
                    fit: BoxFit.contain,
                    colorFilter: const ColorFilter.mode(
                      AppColors.textDefault,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: AppTextStyles.textSmRegular.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          value,
                          textDirection: ltrValue ? TextDirection.ltr : null,
                          style: AppTextStyles.textMdRegular.copyWith(
                            color: muted
                                ? AppColors.textSecondary
                                : AppColors.textDefault,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onTap != null)
                  Transform.flip(
                    flipX: ltr,
                    child: SvgPicture.asset(
                      'assets/icons/address/chevron.svg',
                      width: 24.r,
                      height: 24.r,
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
