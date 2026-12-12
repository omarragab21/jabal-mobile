import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/shimmer.dart';
import '../../domain/entities/brand.dart';
import '../cubit/brands_cubit.dart';
import '../widgets/brand_tile.dart';
import 'category_page.dart' show HeaderCartButton;

/// Every brand as a grid of logos (3 across); a tap opens the brand's
/// products.
class BrandsPage extends StatefulWidget {
  const BrandsPage({super.key, required this.onOpenCart, this.onOpenBrand});

  final ValueChanged<BuildContext> onOpenCart;
  final void Function(BuildContext context, Brand brand)? onOpenBrand;

  @override
  State<BrandsPage> createState() => _BrandsPageState();
}

class _BrandsPageState extends State<BrandsPage> {
  String? _languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.locale.languageCode;
    if (code != _languageCode) {
      _languageCode = code;
      context.read<BrandsCubit>().load(code);
    }
  }

  String _t(String key) => 'home.$key'.tr(context: context);

  Widget _message(String text, {String? actionLabel, VoidCallback? onAction}) =>
      Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: AppTextStyles.textMdRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: onAction,
                  child: Text(
                    actionLabel,
                    style: AppTextStyles.textMdBold.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _body(BrandsState state) {
    if (state.status == BrandsStatus.loading) {
      return const SkeletonProductGrid(rows: 3, scrollable: true);
    }
    if (state.status == BrandsStatus.failed) {
      return _message(
        _t('brands_error'),
        actionLabel: _t('retry'),
        onAction: () => context.read<BrandsCubit>().load(_languageCode ?? 'ar'),
      );
    }
    if (state.brands.isEmpty) return _message(_t('brands_empty'));
    const columns = 3;
    final rows = (state.brands.length / columns).ceil();
    return ListView.separated(
      key: const ValueKey('brands-grid'),
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
      itemCount: rows,
      separatorBuilder: (_, _) => SizedBox(height: 16.h),
      itemBuilder: (context, row) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = row * columns; i < (row + 1) * columns; i++) ...[
            if (i > row * columns) SizedBox(width: 16.w),
            Expanded(
              child: i < state.brands.length
                  ? BrandTile(
                      key: ValueKey('brand-${state.brands[i].id}'),
                      brand: state.brands[i],
                      onTap: () =>
                          widget.onOpenBrand?.call(context, state.brands[i]),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: BlocBuilder<BrandsCubit, BrandsState>(
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: AppPageHeader(
                title: _t('brands_title'),
                trailing: HeaderCartButton(
                  count: state.cartCount,
                  label: 'nav.cart'.tr(context: context),
                  onTap: () => widget.onOpenCart(context),
                ),
              ),
            ),
            Expanded(child: _body(state)),
          ],
        ),
      ),
    );
  }
}
