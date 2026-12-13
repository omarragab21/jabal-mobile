import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_options_sheet.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../../../core/widgets/app_switch.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/auth_messages.dart';
import '../../../auth/presentation/widgets/country_picker_sheet.dart';
import '../../../auth/presentation/widgets/phone_field.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/jordan_places.dart';
import '../cubit/address_form_cubit.dart';

/// The website's address form in the app's look: recipient, phone, city and
/// area, the address in detail, delivery notes and "make default".
/// [onSaved] gets the finished [Address]; [onDelete] (the edit case) adds a
/// delete button and returns true when it deleted.
class AddressDetailsPage extends StatefulWidget {
  const AddressDetailsPage({super.key, required this.onSaved, this.onDelete});

  final ValueChanged<Address> onSaved;
  final Future<bool> Function()? onDelete;

  @override
  State<AddressDetailsPage> createState() => _AddressDetailsPageState();
}

class _AddressDetailsPageState extends State<AddressDetailsPage> {
  late final AddressFormCubit _cubit = context.read<AddressFormCubit>();
  late final TextEditingController _name = TextEditingController(
    text: _cubit.valueOf(AddressField.name),
  );
  late final TextEditingController _phone = TextEditingController(
    text: _cubit.phoneText,
  );
  late final TextEditingController _details = TextEditingController(
    text: _cubit.valueOf(AddressField.details),
  );
  late final TextEditingController _notes = TextEditingController(
    text: _cubit.valueOf(AddressField.notes),
  );

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _details.dispose();
    _notes.dispose();
    super.dispose();
  }

  String _t(String key) => 'address.form.$key'.tr(context: context);

  Future<void> _pick({
    required String title,
    required List<Place> options,
    required String selected,
    required ValueChanged<String> onPicked,
  }) async {
    // Taken off the field itself, so closing the sheet does not hand the
    // focus (and the keyboard) back to it.
    FocusManager.instance.primaryFocus?.unfocus();
    final language = context.locale.languageCode;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    // A long list (Amman's areas) gets a fixed height and builds its rows
    // lazily: laying them all out at once made the sheet open late on
    // low-end phones. A short one keeps its own height.
    final long = options.length > 8;
    final list = ListView.builder(
      shrinkWrap: !long,
      itemCount: options.length,
      itemBuilder: (_, i) {
        final place = options[i];
        return _PlaceOption(
          label: place.label(language),
          selected: place.ar == selected,
          onTap: (sheet) => Navigator.of(sheet).pop(place.ar),
        );
      },
    );
    final picked = await showOptionsSheet<String>(
      context,
      title: title,
      children: [
        if (long)
          SizedBox(height: maxHeight, child: list)
        else
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: list,
          ),
      ],
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    final language = context.locale.languageCode;
    return BlocListener<AddressFormCubit, AddressFormState>(
      listenWhen: (p, c) => p.saved == null && c.saved != null,
      listener: (_, state) => widget.onSaved(state.saved!),
      child: BlocBuilder<AddressFormCubit, AddressFormState>(
        builder: (context, state) {
          String? error(AddressField field, String group) =>
              AuthMessages.validation(context, group, state.errors[field]);
          return AppSubPage(
            title: _t(cubit.editing == null ? 'add_title' : 'edit_title'),
            body: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(16.w, 24.h, 16.w, 16.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppTextField(
                    key: const ValueKey('address-name'),
                    label: _t('recipient_name'),
                    hint: _t('recipient_name_hint'),
                    controller: _name,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    errorText: error(AddressField.name, 'address_name'),
                    onChanged: (v) => cubit.changed(AddressField.name, v),
                  ),
                  SizedBox(height: 16.h),
                  PhoneField(
                    label: _t('phone'),
                    hint: 'auth.fields.phone_hint'.tr(context: context),
                    country: state.country,
                    controller: _phone,
                    errorText: AuthMessages.validation(
                      context,
                      'phone',
                      state.errors[AddressField.phone],
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (v) => cubit.changed(AddressField.phone, v),
                    onCountryTap: () => CountryPickerSheet.show(
                      context,
                      title: 'auth.country.title'.tr(context: context),
                      searchHint: 'auth.country.search'.tr(context: context),
                      emptyLabel: 'auth.country.empty'.tr(context: context),
                      languageCode: language,
                      selected: state.country,
                      onSelected: cubit.countryChanged,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PickerField(
                          key: const ValueKey('address-city'),
                          label: _t('city'),
                          hint: _t('choose_city'),
                          value: state.city.isEmpty
                              ? null
                              : JordanPlaces.label(state.city, language),
                          errorText: error(AddressField.city, 'address_city'),
                          onTap: () => _pick(
                            title: _t('choose_city'),
                            options: state.cities,
                            selected: state.city,
                            onPicked: cubit.cityChanged,
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: _PickerField(
                          key: const ValueKey('address-area'),
                          label: _t('area'),
                          hint: _t('choose_area'),
                          value: state.area.isEmpty
                              ? null
                              : JordanPlaces.label(state.area, language),
                          errorText: error(AddressField.area, 'address_area'),
                          // Locked until a city is picked, as on the website.
                          onTap: state.areas.isEmpty
                              ? null
                              : () => _pick(
                                  title: _t('choose_area'),
                                  options: state.areas,
                                  selected: state.area,
                                  onPicked: cubit.areaChanged,
                                ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  AppTextField(
                    key: const ValueKey('address-details'),
                    label: _t('details'),
                    hint: _t('details_hint'),
                    controller: _details,
                    minLines: 3,
                    maxLines: 6,
                    errorText: error(AddressField.details, 'address_details'),
                    onChanged: (v) => cubit.changed(AddressField.details, v),
                  ),
                  SizedBox(height: 16.h),
                  AppTextField(
                    key: const ValueKey('address-notes'),
                    label: _t('notes'),
                    hint: _t('notes_hint'),
                    controller: _notes,
                    minLines: 2,
                    maxLines: 5,
                    errorText: error(AddressField.notes, 'address_notes'),
                    onChanged: (v) => cubit.changed(AddressField.notes, v),
                  ),
                  SizedBox(height: 16.h),
                  _DefaultToggle(
                    label: _t('make_default'),
                    value: state.isDefault,
                    onChanged: cubit.defaultChanged,
                  ),
                  if (widget.onDelete != null) ...[
                    SizedBox(height: 24.h),
                    AppButton(
                      label: _t('delete'),
                      variant: AppButtonVariant.secondary,
                      onPressed: () async {
                        final deleted = await widget.onDelete!();
                        if (deleted && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
            bottom: AppButton(label: _t('save'), onPressed: cubit.submit),
          );
        },
      ),
    );
  }
}

/// A list field in the look of [AppTextField]: label over a 44pt box that
/// shows the choice or [hint]. Greyed out while [onTap] is null.
class _PickerField extends StatelessWidget {
  const _PickerField({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.onTap,
    this.errorText,
  });

  final String label;
  final String hint;
  final String? value;
  final VoidCallback? onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.textMdRegular.copyWith(
            color: AppColors.textDefault,
          ),
        ),
        SizedBox(height: 6.h),
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          value: value ?? hint,
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(4.r),
            child: Container(
              height: 44.h,
              padding: EdgeInsetsDirectional.only(start: 14.w, end: 8.w),
              decoration: BoxDecoration(
                color: enabled
                    ? AppColors.white
                    : AppColors.border.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(
                  color: hasError ? AppColors.error : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.textMdRegular.copyWith(
                        color: value == null
                            ? AppColors.textSecondary
                            : AppColors.textDefault,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22.r,
                    color: enabled
                        ? AppColors.textDefault
                        : AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) ...[
          SizedBox(height: 4.h),
          Text(
            errorText!,
            style: AppTextStyles.textXsRegular.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );
  }
}

/// One city or area in the picker sheet; a filled radio when chosen.
class _PlaceOption extends StatelessWidget {
  const _PlaceOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;

  /// Gets the sheet's context, to close it with the choice.
  final void Function(BuildContext sheet) onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      onTap: () => onTap(context),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textDefault,
                ),
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ],
        ),
      ),
    ),
  );
}

/// "Make this address the default": the label and the app's switch.
class _DefaultToggle extends StatelessWidget {
  const _DefaultToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    key: const ValueKey('address-default'),
    onTap: () => onChanged(!value),
    child: Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.textMdRegular.copyWith(
                color: AppColors.textDefault,
              ),
            ),
          ),
          AppSwitch(value: value, onChanged: onChanged, label: label),
        ],
      ),
    ),
  );
}
