import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/app_currency.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/product_variant.dart';
import '../../domain/entities/variant_picker.dart';

/// The option groups of a product. A single group of plain options (pack
/// sizes) is a list with each version's price; colours, and products with
/// several groups, are compact chips.
class VariantSelector extends StatelessWidget {
  const VariantSelector({
    super.key,
    required this.groups,
    required this.onSelect,
  });

  final List<VariantGroup> groups;
  final ValueChanged<ProductVariant> onSelect;

  void _tap(VariantChoice choice) {
    if (choice.selected) return;
    HapticFeedback.selectionClick();
    onSelect(choice.target);
  }

  @override
  Widget build(BuildContext context) {
    final asList = groups.length == 1 && !groups.single.isColor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, group) in groups.indexed) ...[
          if (index > 0) SizedBox(height: 16.h),
          _GroupTitle(
            name: group.name,
            selected: _label(context, group.selected),
          ),
          SizedBox(height: 8.h),
          if (asList)
            for (final (i, choice) in group.choices.indexed) ...[
              if (i > 0) SizedBox(height: 8.h),
              _OptionRow(
                key: _key(group, choice),
                label: _label(context, choice),
                choice: choice,
                onTap: () => _tap(choice),
              ),
            ]
          else
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                for (final choice in group.choices)
                  _OptionChip(
                    key: _key(group, choice),
                    label: _label(context, choice),
                    choice: choice,
                    onTap: () => _tap(choice),
                  ),
              ],
            ),
        ],
      ],
    );
  }

  static Key _key(VariantGroup group, VariantChoice choice) =>
      ValueKey('variant-${group.name}-${choice.value?.id ?? 0}');

  static String _label(BuildContext context, VariantChoice choice) =>
      choice.value?.name ??
      'product_details.standard_option'.tr(context: context);
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle({required this.name, required this.selected});

  final String name;
  final String selected;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: '$name: ',
      style: AppTextStyles.textMdRegular.copyWith(
        color: AppColors.textSecondary,
      ),
      children: [
        TextSpan(
          text: selected,
          style: AppTextStyles.textMdBold.copyWith(
            color: AppColors.textDefault,
          ),
        ),
      ],
    ),
  );
}

/// The frame every option shares: green when selected, grey otherwise.
class _OptionFrame extends StatelessWidget {
  const _OptionFrame({
    required this.choice,
    required this.label,
    required this.padding,
    required this.onTap,
    required this.child,
  });

  final VariantChoice choice;
  final String label;
  final EdgeInsetsGeometry padding;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final selected = choice.selected;
    final radius = BorderRadius.circular(4.r);
    return Semantics(
      button: true,
      selected: selected,
      label: choice.target.inStock
          ? label
          : '$label, ${'product_details.unavailable_option'.tr(context: context)}',
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.06)
              : AppColors.white,
          borderRadius: radius,
          border: Border.all(
            color: selected
                ? AppColors.primary
                : choice.target.inStock
                ? AppColors.border
                : AppColors.neutral200,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Only sold out is struck through and greyed. A choice that also changes
/// another group looks like any other; the group titles show what changed.
TextStyle _labelStyle(VariantChoice choice) {
  final inStock = choice.target.inStock;
  return (choice.selected
          ? AppTextStyles.textSmBold
          : AppTextStyles.textSmRegular)
      .copyWith(
        color: !inStock ? AppColors.textDisabled : AppColors.textDefault,
        decoration: inStock ? null : TextDecoration.lineThrough,
      );
}

/// One pack size: radio mark, name, and that version's price at the end.
class _OptionRow extends StatelessWidget {
  const _OptionRow({
    super.key,
    required this.label,
    required this.choice,
    required this.onTap,
  });

  final String label;
  final VariantChoice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    String money(double v) => AppCurrency.format(context, v.toStringAsFixed(2));
    final target = choice.target;
    return _OptionFrame(
      choice: choice,
      label: '$label, ${money(target.finalPrice)}',
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      onTap: onTap,
      child: Row(
        children: [
          Icon(
            choice.selected
                ? Icons.radio_button_checked
                : Icons.radio_button_off,
            size: 20.r,
            color: choice.selected ? AppColors.primary : AppColors.border,
          ),
          SizedBox(width: 8.w),
          Expanded(child: Text(label, style: _labelStyle(choice))),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                money(target.finalPrice),
                style: AppTextStyles.textSmBold.copyWith(
                  color: target.inStock
                      ? AppColors.primary
                      : AppColors.textDisabled,
                ),
              ),
              if (!target.inStock)
                Text(
                  'product_details.unavailable_option'.tr(context: context),
                  style: AppTextStyles.textXsRegular.copyWith(
                    color: AppColors.error,
                  ),
                )
              else if (target.hasDiscount)
                Text(
                  money(target.price),
                  style: AppTextStyles.textXsRegular.copyWith(
                    color: AppColors.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A compact option; a colour shows its swatch before the name.
class _OptionChip extends StatelessWidget {
  const _OptionChip({
    super.key,
    required this.label,
    required this.choice,
    required this.onTap,
  });

  final String label;
  final VariantChoice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = _color(choice.value?.colorHex);
    return _OptionFrame(
      choice: choice,
      label: label,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: 40.w),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (swatch != null) ...[
              Container(
                width: 18.r,
                height: 18.r,
                decoration: BoxDecoration(
                  color: swatch,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
              ),
              SizedBox(width: 8.w),
            ],
            Flexible(child: Text(label, style: _labelStyle(choice))),
          ],
        ),
      ),
    );
  }

  /// `#rrggbb`, or `#rrggbbaa` as the web writes it.
  static Color? _color(String? hex) {
    if (hex == null) return null;
    var digits = hex.substring(1);
    digits = digits.length == 8
        ? digits.substring(6) + digits.substring(0, 6)
        : 'ff$digits';
    final value = int.tryParse(digits, radix: 16);
    return value == null ? null : Color(value);
  }
}
