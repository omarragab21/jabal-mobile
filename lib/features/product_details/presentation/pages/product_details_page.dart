import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/appearance/app_currency.dart';
import '../../../../core/images/app_image_cache.dart';
import '../../../../core/sharing/share_flow.dart';
import '../../../../core/sharing/share_sheet.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../../../core/widgets/app_sub_page.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/count_badge.dart';
import '../../../home/presentation/cubit/favorites_cubit.dart';
import '../../domain/entities/product_details.dart';
import '../cubit/product_details_cubit.dart';
import '../widgets/add_to_cart_bar.dart';
import '../widgets/page_dots.dart';
import '../widgets/product_info.dart';
import '../widgets/round_icon_button.dart';
import '../widgets/viewers_chip.dart';
import 'image_preview_page.dart';
import '../../../../core/widgets/shimmer.dart';

/// A product's page: pictures with the floating actions, the name, price and
/// description, and the bar to choose a quantity and add it to the cart (or
/// update the cart line it was opened from).
class ProductDetailsPage extends StatefulWidget {
  const ProductDetailsPage({
    super.key,
    required this.onOpenCart,
    required this.onOpenCategory,
  });

  /// The cart button was tapped; gets this page's context to navigate with.
  final ValueChanged<BuildContext> onOpenCart;

  /// The category name was tapped: open that category.
  final void Function(BuildContext context, int categoryId) onOpenCategory;

  @override
  State<ProductDetailsPage> createState() => _ProductDetailsPageState();
}

class _ProductDetailsPageState extends State<ProductDetailsPage> {
  String? _languageCode;
  final PageController _pages = PageController();
  final ScrollController _scroll = ScrollController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = context.locale.languageCode;
    if (code != _languageCode) {
      _languageCode = code;
      context.read<ProductDetailsCubit>().load(code);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _t(String key) => 'product_details.$key'.tr(context: context);

  Future<void> _submit(ProductDetailsCubit cubit) async {
    final update = cubit.args.isUpdate;
    final done = await cubit.submit();
    if (!mounted) return;
    showAppToast(
      context,
      done
          ? _t(update ? 'cart_updated' : 'added_to_cart')
          : _t('submit_failed'),
      error: !done,
    );
    if (done && update) Navigator.of(context).pop(cubit.state.quantity);
  }

  Future<void> _share(ProductDetailsCubit cubit, ProductDetails product) async {
    final target = await showShareSheet(context, title: _t('share_title'));
    if (target == null || !mounted) return;
    final outcome = await cubit.share(
      target,
      'product_details.share_message'.tr(
        context: context,
        namedArgs: {'name': product.name},
      ),
    );
    if (mounted) showShareFeedback(context, outcome);
  }

  void _preview(ProductDetails product, int index) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => ImagePreviewPage(
            images: [for (final g in product.gallery) g.url],
            initialIndex: index,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProductDetailsCubit>();
    return BlocListener<ProductDetailsCubit, ProductDetailsState>(
      // The pictures the carousel has not shown yet start downloading now,
      // so a swipe, or another version, finds them ready.
      listenWhen: (p, c) =>
          c.product != null &&
          (p.status != c.status || p.imageIndex != c.imageIndex),
      listener: (context, state) {
        final product = state.product!;
        // Choosing a version (or the first load) moves the carousel to its
        // pictures; a swipe already is there.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_pages.hasClients) return;
          final page = _pages.page?.round() ?? 0;
          if (page == state.imageIndex) return;
          if ((page - state.imageIndex).abs() > 1) {
            _pages.jumpToPage(state.imageIndex);
          } else {
            _pages.animateToPage(
              state.imageIndex,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
        AppImageCacheManager.precache(context, [
          for (final g in product.gallery) g.url,
        ]);
      },
      child: BlocBuilder<ProductDetailsCubit, ProductDetailsState>(
        builder: (context, state) {
          final product = state.product;
          if (state.status == ProductDetailsStatus.loading || product == null) {
            return AppSubPage(
              title: '',
              backgroundColor: AppColors.backgroundBody,
              body: state.status == ProductDetailsStatus.failed
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _t('error'),
                            style: AppTextStyles.textMdRegular.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextButton(
                            onPressed: () => cubit.load(_languageCode ?? 'ar'),
                            child: Text('home.retry'.tr(context: context)),
                          ),
                        ],
                      ),
                    )
                  : const SkeletonDetails(),
            );
          }
          return Scaffold(
            backgroundColor: AppColors.backgroundBody,
            body: Column(
              children: [
                Expanded(
                  child: _StatusBarBackdrop(
                    controller: _scroll,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Gallery(
                            product: product,
                            favoriteId: cubit.args.productId,
                            controller: _pages,
                            cartCount: state.cartCount,
                            onPageChanged: cubit.selectImage,
                            onOpenImage: () =>
                                _preview(product, state.imageIndex),
                            onBack: () => Navigator.of(context).maybePop(),
                            onShare: () => _share(cubit, product),
                            onCart: () => widget.onOpenCart(context),
                            backLabel: _t('back'),
                            shareLabel: _t('share'),
                            cartLabel: _t('cart'),
                          ),
                          SizedBox(height: 12.h),
                          PageDots(
                            count: product.gallery.length,
                            index: state.imageIndex,
                          ),
                          ProductInfo(
                            product: product,
                            onOpenCategory: () => widget.onOpenCategory(
                              context,
                              product.categoryId,
                            ),
                            onSelectVariant: cubit.selectVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AddToCartBar(
                  quantity: state.quantity,
                  onDecrement: state.canDecrement ? cubit.decrement : null,
                  onIncrement: state.canIncrement ? cubit.increment : null,
                  decrementLabel: _t('decrease'),
                  incrementLabel: _t('increase'),
                  label: !product.inStock
                      ? _t('out_of_stock')
                      : _t(cubit.args.isUpdate ? 'update' : 'add_to_cart'),
                  total: product.inStock
                      ? AppCurrency.format(
                          context,
                          state.total.toStringAsFixed(2),
                        )
                      : null,
                  onPressed: product.inStock && !state.submitting
                      ? () => _submit(cubit)
                      : null,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Once the pictures have scrolled away, keeps the clock and battery readable
/// over the text passing under them.
class _StatusBarBackdrop extends StatelessWidget {
  const _StatusBarBackdrop({required this.controller, required this.child});

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.paddingOf(context).top;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: height,
          child: ListenableBuilder(
            listenable: controller,
            builder: (_, _) {
              final covered =
                  controller.hasClients && controller.offset > 456.h - height;
              return covered
                  ? const ColoredBox(
                      key: ValueKey('product-status-backdrop'),
                      color: AppColors.backgroundBody,
                    )
                  : const SizedBox.shrink();
            },
          ),
        ),
      ],
    );
  }
}

/// The picture area: swipeable pictures under the floating buttons, with the
/// "viewing now" tab on its bottom edge.
class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.product,
    required this.favoriteId,
    required this.controller,
    required this.cartCount,
    required this.onPageChanged,
    required this.onOpenImage,
    required this.onBack,
    required this.onShare,
    required this.onCart,
    required this.backLabel,
    required this.shareLabel,
    required this.cartLabel,
  });

  final ProductDetails product;

  /// The product the page was opened for: the heart stays on it whichever
  /// version is shown, as the catalogue lists that one.
  final int favoriteId;
  final PageController controller;
  final int cartCount;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onOpenImage;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onCart;
  final String backLabel;
  final String shareLabel;
  final String cartLabel;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final gallery = product.gallery;
    return SizedBox(
      height: 456.h,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: controller,
            itemCount: gallery.isEmpty ? 1 : gallery.length,
            onPageChanged: onPageChanged,
            itemBuilder: (_, i) => GestureDetector(
              onTap: gallery.isEmpty ? null : onOpenImage,
              child: AppNetworkImage(
                url: gallery.isEmpty ? null : gallery[i].url,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
              child: Align(
                alignment: Alignment.topCenter,
                child: Row(
                  children: [
                    RoundIconButton(
                      key: const ValueKey('product-back'),
                      label: backLabel,
                      onTap: onBack,
                      // The asset points right (RTL "back"), mirrored in LTR.
                      child: Transform.flip(
                        flipX: !rtl,
                        child: SvgPicture.asset(
                          'assets/icons/arrow_back.svg',
                          width: 24.r,
                          height: 24.r,
                        ),
                      ),
                    ),
                    const Spacer(),
                    _FavoriteAction(productId: favoriteId),
                    SizedBox(width: 8.w),
                    RoundIconButton(
                      key: const ValueKey('product-share'),
                      label: shareLabel,
                      onTap: onShare,
                      child: SvgPicture.asset(
                        'assets/icons/account/share.svg',
                        width: 24.r,
                        height: 24.r,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    RoundIconButton(
                      key: const ValueKey('product-cart'),
                      label: cartLabel,
                      onTap: onCart,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/home/cart_bag.svg',
                            width: 24.r,
                            height: 24.r,
                          ),
                          PositionedDirectional(
                            top: -8.r,
                            end: -6.r,
                            child: CountBadge(count: cartCount),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (product.viewersNow > 0)
            PositionedDirectional(
              end: 0,
              bottom: 16.h,
              child: ViewersChip(count: product.viewersNow),
            ),
        ],
      ),
    );
  }
}

class _FavoriteAction extends StatelessWidget {
  const _FavoriteAction({required this.productId});

  final int productId;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<FavoritesCubit, Set<int>, bool>(
      selector: (ids) => ids.contains(productId),
      builder: (context, favorite) => RoundIconButton(
        key: const ValueKey('product-favorite'),
        label: (favorite ? 'home.remove_favorite' : 'home.add_favorite').tr(
          context: context,
        ),
        onTap: () => context.read<FavoritesCubit>().toggleId(productId),
        child: favorite
            ? Icon(Icons.favorite, size: 24.r, color: AppColors.error)
            : SvgPicture.asset(
                'assets/icons/home/heart.svg',
                width: 24.r,
                height: 24.r,
              ),
      ),
    );
  }
}
