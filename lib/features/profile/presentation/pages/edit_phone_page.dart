import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../../auth/presentation/auth_messages.dart';
import '../../../auth/presentation/widgets/country_picker_sheet.dart';
import '../../../auth/presentation/widgets/phone_field.dart';
import '../cubit/edit_phone_cubit.dart';

/// Changing the account number. Pops with `true` once it is saved.
class EditPhonePage extends StatefulWidget {
  const EditPhonePage({super.key});

  @override
  State<EditPhonePage> createState() => _EditPhonePageState();
}

class _EditPhonePageState extends State<EditPhonePage> {
  final TextEditingController _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String _t(String key) => 'profile.$key'.tr(context: context);

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EditPhoneCubit>();
    return BlocConsumer<EditPhoneCubit, EditPhoneState>(
      listenWhen: (p, c) => !p.saved && c.saved,
      listener: (context, _) => Navigator.of(context).pop(true),
      builder: (context, state) => AppSubPage(
        title: _t('edit_phone'),
        loading: state.busy,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PhoneField(
                label: 'auth.fields.phone'.tr(context: context),
                hint: 'auth.fields.phone_hint'.tr(context: context),
                country: state.country,
                controller: _phone,
                errorText: state.sameNumber
                    ? _t('phone_same')
                    : AuthMessages.validation(
                        context,
                        'phone',
                        state.numberError,
                      ),
                textInputAction: TextInputAction.done,
                onChanged: cubit.numberChanged,
                onCountryTap: () => CountryPickerSheet.show(
                  context,
                  title: 'auth.country.title'.tr(context: context),
                  searchHint: 'auth.country.search'.tr(context: context),
                  emptyLabel: 'auth.country.empty'.tr(context: context),
                  languageCode: context.locale.languageCode,
                  selected: state.country,
                  onSelected: cubit.countryChanged,
                ),
              ),
              if (state.failure != null) ...[
                SizedBox(height: 8.h),
                Text(
                  AuthMessages.failureText(context, state.failure!),
                  key: const ValueKey('save-failed'),
                  style: AppTextStyles.textSmRegular.copyWith(
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
        bottom: AppButton(
          label: _t('save'),
          onPressed: state.busy ? null : cubit.save,
        ),
      ),
    );
  }
}
