import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/app_appearance.dart';
import '../../../../core/appearance/appearance_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/product_details.dart';

/// "تفاصيل المنتج": the tabs set in the dashboard (Mobile settings > Product
/// details), in that order and under those names. A tab the product has
/// nothing for is left out; a single tab shows without the tab bar.
class ProductTabsSection extends StatefulWidget {
  const ProductTabsSection({super.key, required this.product});

  final ProductDetails product;

  @override
  State<ProductTabsSection> createState() => _ProductTabsSectionState();
}

class _ProductTabsSectionState extends State<ProductTabsSection> {
  ProductTabSource? _selected;

  bool _has(ProductTabSource source) {
    final p = widget.product;
    return switch (source) {
      ProductTabSource.overview => p.description.isNotEmpty,
      ProductTabSource.features => p.features.isNotEmpty,
      ProductTabSource.specs => p.attributes.isNotEmpty,
      ProductTabSource.installation => p.usage.isNotEmpty,
      ProductTabSource.shipping => p.shippingNotes.isNotEmpty,
    };
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.locale.languageCode;
    final tabs = [
      for (final tab in AppearanceScope.of(context).store.productTabs)
        if (_has(tab.source)) tab,
    ];
    final selected = tabs.any((t) => t.source == _selected)
        ? _selected
        : tabs.firstOrNull?.source;
    String title(ProductTab tab) => tab.title.isEmpty
        ? 'product_details.tab_${tab.source.name}'.tr(context: context)
        : tab.title.of(lang);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'product_details.details_title'.tr(context: context),
          style: AppTextStyles.textLgBold.copyWith(
            color: AppColors.textDefault,
          ),
        ),
        if (tabs.length > 1) ...[
          SizedBox(height: 12.h),
          SingleChildScrollView(
            key: const ValueKey('product-tab-bar'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (index, tab) in tabs.indexed) ...[
                  if (index > 0) SizedBox(width: 8.w),
                  _TabChip(
                    key: ValueKey('product-tab-${tab.source.name}'),
                    label: title(tab),
                    selected: tab.source == selected,
                    onTap: () => setState(() => _selected = tab.source),
                  ),
                ],
              ],
            ),
          ),
        ],
        SizedBox(height: 12.h),
        if (selected != null)
          KeyedSubtree(
            key: ValueKey('product-tab-content-${selected.name}'),
            child: _content(selected),
          ),
      ],
    );
  }

  Widget _content(ProductTabSource source) {
    final product = widget.product;
    final style = AppTextStyles.textMdRegular.copyWith(
      color: AppColors.textLabel,
      height: 1.6,
    );
    return switch (source) {
      ProductTabSource.overview => Text(product.description, style: style),
      ProductTabSource.features => _Notes(product.features, style),
      ProductTabSource.installation => _Notes(
        product.usage,
        style,
        numbered: true,
      ),
      ProductTabSource.shipping => _Notes(product.shippingNotes, style),
      ProductTabSource.specs => Column(
        children: [
          for (final (index, attribute) in product.attributes.indexed) ...[
            if (index > 0)
              const Divider(height: 1, color: AppColors.neutral200),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      attribute.name,
                      style: AppTextStyles.textSmRegular.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 2,
                    child: Text(
                      attribute.values.map((v) => v.name).join(' / '),
                      style: AppTextStyles.textSmBold.copyWith(
                        color: AppColors.textDefault,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    };
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20.r);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.backgroundBody,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            child: Text(
              label,
              style: AppTextStyles.textSmBold.copyWith(
                color: selected ? AppColors.white : AppColors.textLabel,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One store note per line, with a tick, or a step number.
class _Notes extends StatelessWidget {
  const _Notes(this.notes, this.style, {this.numbered = false});

  final List<String> notes;
  final TextStyle style;
  final bool numbered;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, note) in notes.indexed)
        Padding(
          padding: EdgeInsets.only(top: index > 0 ? 8.h : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 24.w,
                child: numbered
                    ? Text(
                        '${index + 1}.',
                        style: style.copyWith(color: AppColors.primary),
                      )
                    : Padding(
                        padding: EdgeInsets.only(top: 3.h),
                        child: Icon(
                          Icons.check_circle_outline,
                          size: 18.r,
                          color: AppColors.primary,
                        ),
                      ),
              ),
              SizedBox(width: 4.w),
              Expanded(child: Text(note, style: style)),
            ],
          ),
        ),
    ],
  );
}
