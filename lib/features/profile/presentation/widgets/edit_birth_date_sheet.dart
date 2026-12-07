import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/auth_messages.dart';
import '../cubit/edit_birth_date_cubit.dart';

/// Changing the birth date in a bottom sheet that slides up from the bottom,
/// with the iOS wheel date picker. The picker, the month names and the digits
/// follow the app language. Closes with `true` once it is saved.
class EditBirthDateSheet extends StatelessWidget {
  const EditBirthDateSheet({super.key});

  /// Opens the sheet over [context]; [create] builds its cubit.
  static Future<bool?> show(
    BuildContext context, {
    required EditBirthDateCubit Function() create,
  }) => showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
    ),
    builder: (_) => BlocProvider(
      create: (_) => create(),
      child: const EditBirthDateSheet(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EditBirthDateCubit>();
    final locale = context.locale.toLanguageTag();
    return BlocConsumer<EditBirthDateCubit, EditBirthDateState>(
      listenWhen: (p, c) => !p.saved && c.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.neutral200,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'profile.edit_birth_date'.tr(context: context),
                textAlign: TextAlign.center,
                style: AppTextStyles.textLgBold.copyWith(
                  color: AppColors.textDefault,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                DateFormat.yMMMMd(locale).format(state.date),
                key: const ValueKey('birth-date-value'),
                textAlign: TextAlign.center,
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: 8.h),
              SizedBox(
                height: 216.h,
                child: CupertinoTheme(
                  data: const CupertinoThemeData(
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: TextStyle(
                        color: AppColors.textDefault,
                        fontSize: 21,
                      ),
                    ),
                  ),
                  child: CupertinoDatePicker(
                    key: const ValueKey('birth-date-picker'),
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: state.date,
                    minimumDate: EditBirthDateCubit.minimum,
                    maximumDate: cubit.maximum,
                    onDateTimeChanged: cubit.dateChanged,
                  ),
                ),
              ),
              if (state.failure != null) ...[
                SizedBox(height: 8.h),
                Text(
                  AuthMessages.failureText(context, state.failure!),
                  key: const ValueKey('save-failed'),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.textSmRegular.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ],
              SizedBox(height: 16.h),
              AppButton(
                label: 'profile.save'.tr(context: context),
                onPressed: state.busy ? null : cubit.save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
