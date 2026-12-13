import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/appearance/appearance_scope.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../cubit/favorites_cubit.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import 'news_pages.dart';
import 'offer_page.dart';
import '../widgets/offer_card.dart';
import '../../domain/entities/offer.dart';
import '../widgets/news_ticker.dart';
import '../widgets/ask_cards.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/brands_row.dart';
import '../widgets/category_grid.dart';
import '../widgets/home_search_field.dart';
import '../widgets/product_tile.dart';
import '../widgets/product_section.dart';
import '../../../../core/widgets/shimmer.dart';

/// Home tab: delivery address and product search on top, then the news bar,
/// banners, the two "ask" shortcuts, the categories and a product row per
/// category. Typing in the search box swaps the content for the results.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.animations = true,
    this.onOpenCategories,
    this.onOpenCategory,
    this.onOpenBrands,
    this.onOpenBrand,
    this.onOpenProduct,
    this.onOpenSearch,
    this.deliveryHeaderBuilder,
    this.belowBanner,
    this.onRefresh,
  });

  /// False stops the news bar and the banner auto-play (tests).
  final bool animations;

  /// "All categories" tile.
  final VoidCallback? onOpenCategories;

  /// A category tile or a section arrow.
  final ValueChanged<ProductCategory>? onOpenCategory;

  /// The brands row's arrow: open the list of all brands.
  final VoidCallback? onOpenBrands;

  /// A brand logo was tapped.
  final ValueChanged<Brand>? onOpenBrand;

  /// A product card was tapped.
  final ProductOpener? onOpenProduct;

  /// The search field was tapped: open the search screen.
  final VoidCallback? onOpenSearch;

  /// Builds the delivery address line with the given widget (the search
  /// field) under it. Without it the search field stands alone.
  final Widget Function(Widget below)? deliveryHeaderBuilder;

  /// Shown right under the banners (the delivery cards of the orders still
  /// on their way). It sizes itself, down to nothing.
  final Widget? belowBanner;

  /// Pull to refresh also asks this (the orders) to reload.
  final VoidCallback? onRefresh;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  /// The brands row comes after this many product rows.
  static const int _brandsAfter = 2;

  String? _languageCode;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // First build, and again whenever the app language changes.
    final code = context.locale.languageCode;
    if (code != _languageCode) {
      _languageCode = code;
      context.read<HomeCubit>().load(code);
    }
  }

  String _t(String key) => 'home.$key'.tr(context: context);

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  /// Opens WhatsApp with the support team and a ready-made [messageKey].
  Future<void> _askSupport(String messageKey) async {
    final opened = await context.read<HomeCubit>().contactSupport(
      _t(messageKey),
    );
    if (!opened && mounted) _toast(_t('whatsapp_failed'));
  }

  Widget _card(Product product) {
    final cubit = context.read<HomeCubit>();
    return ProductTile(
      key: ValueKey('product-${product.id}'),
      product: product,
      onTap: () => widget.onOpenProduct?.call(context, product),
      onAddToCart: () async {
        await cubit.addToCart(product);
        if (mounted) showAddedToCart(context, product);
      },
    );
  }

  void _openOffer(Offer offer) {
    // The pushed page needs the cubits the product cards use.
    final home = context.read<HomeCubit>();
    final favorites = context.read<FavoritesCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: home),
            BlocProvider.value(value: favorites),
          ],
          child: OfferPage(
            offer: offer,
            productCard: (page, product) => ProductTile(
              key: ValueKey('offer-product-${product.id}'),
              product: product,
              onTap: () => widget.onOpenProduct?.call(page, product),
              onAddToCart: () async {
                await home.addToCart(product);
                if (page.mounted) showAddedToCart(page, product);
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.white,
      child: SafeArea(
        bottom: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
                child: Builder(
                  builder: (context) {
                    // The field only opens the search screen.
                    final search = HomeSearchField(
                      readOnly: true,
                      onTap: widget.onOpenSearch,
                      hint: _t('search_hint'),
                      clearLabel: _t('clear_search'),
                    );
                    return widget.deliveryHeaderBuilder?.call(search) ?? search;
                  },
                ),
              ),
              Expanded(child: _homeBody(state)),
            ],
          ),
        ),
      ),
    );
  }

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
              if (actionLabel != null) ...[
                SizedBox(height: 12.h),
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
            ],
          ),
        ),
      );

  Widget _loader() => const SkeletonHome();

  Widget _homeBody(HomeState state) {
    final cubit = context.read<HomeCubit>();
    if (state.status == HomeStatus.loading) return _loader();
    if (state.status == HomeStatus.failed) {
      return _message(
        _t('error'),
        actionLabel: _t('retry'),
        onAction: () => cubit.load(_languageCode ?? 'ar'),
      );
    }
    final data = state.data;
    final store = AppearanceScope.of(context).store;
    final lang = _languageCode ?? 'ar';
    // The dashboard's news lines and product lists replace the app's own.
    final sections = store.homeLists.isEmpty
        ? data.sections
        : data.listsOf(store.homeLists, languageCode: lang, defaultTitle: _t);
    final side = EdgeInsets.symmetric(horizontal: 16.w);
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () {
        widget.onRefresh?.call();
        return cubit.refresh();
      },
      child: ListView(
        padding: EdgeInsets.only(bottom: 24.h),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          // The news bar: the lines of the dashboard's news bar module, else
          // the blog posts (`/v1/mobile/blog-posts`); a tap opens the posts.
          if (data.newsLines.isNotEmpty)
            NewsTicker(
              key: const ValueKey('home-news-lines'),
              animate: widget.animations,
              items: data.newsLines,
            )
          else if (data.news.isNotEmpty)
            GestureDetector(
              key: const ValueKey('home-news-bar'),
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NewsListPage(
                    items: data.news,
                    loadBlocks: cubit.newsBlocks,
                  ),
                ),
              ),
              child: NewsTicker(
                animate: widget.animations,
                items: [
                  for (final post in data.news)
                    post.localize(_languageCode ?? 'ar').title,
                ],
              ),
            ),
          if (data.banners.isNotEmpty) ...[
            SizedBox(height: 16.h),
            BannerCarousel(banners: data.banners, autoPlay: widget.animations),
          ],
          if (widget.belowBanner case final below?)
            KeyedSubtree(
              key: const ValueKey('home-below-banner'),
              child: below,
            ),
          if (data.offers.isNotEmpty) ...[
            SizedBox(height: 16.h),
            OffersRow(
              key: const ValueKey('home-offers'),
              title: store.offersTitle.isEmpty
                  ? _t('offers_title')
                  : store.offersTitle.of(lang),
              offers: data.offers,
              onOpen: _openOffer,
            ),
          ],
          SizedBox(height: 16.h),
          Padding(
            padding: side,
            child: AskCardsRow(
              pharmacistLabel: _t('ask_pharmacist'),
              beauticianLabel: _t('ask_beautician'),
              onPharmacist: () => _askSupport('ask_pharmacist_message'),
              onBeautician: () => _askSupport('ask_beautician_message'),
            ),
          ),
          SizedBox(height: 16.h),
          if (!store.categoriesTitle.isEmpty)
            Padding(
              key: const ValueKey('home-categories-title'),
              padding: side.copyWith(bottom: 12.h),
              child: Text(
                store.categoriesTitle.of(lang),
                style: AppTextStyles.textMdBold.copyWith(
                  color: AppColors.textDefault,
                ),
              ),
            ),
          Padding(
            padding: side,
            child: CategoryGrid(
              tiles: [
                CategoryTileData(
                  label: _t('all_categories'),
                  imageAsset: 'assets/images/home/all_categories.png',
                  onTap: widget.onOpenCategories,
                ),
                for (final category in data.categories)
                  CategoryTileData(
                    label: category.name,
                    imageUrl: category.imageUrl,
                    onTap: () => widget.onOpenCategory?.call(category),
                  ),
              ],
            ),
          ),
          for (final (index, section) in sections.indexed) ...[
            // The brands sit after the second product row (or at the end).
            if (index == _brandsAfter && data.brands.isNotEmpty) ...[
              SizedBox(height: 24.h),
              BrandsRow(
                key: const ValueKey('home-brands'),
                title: _t('brands_title'),
                seeAllLabel: _t('see_all'),
                brands: data.brands,
                onSeeAll: widget.onOpenBrands,
                onOpenBrand: widget.onOpenBrand,
              ),
            ],
            SizedBox(height: 24.h),
            ProductSection(
              title: section.title,
              seeAllLabel: _t('see_all'),
              // A list that is not one category opens all categories.
              onSeeAll: () => switch (section.category) {
                final category? => widget.onOpenCategory?.call(category),
                null => widget.onOpenCategories?.call(),
              },
              cards: [for (final p in section.products) _card(p)],
            ),
          ],
          if (sections.length <= _brandsAfter && data.brands.isNotEmpty) ...[
            SizedBox(height: 24.h),
            BrandsRow(
              key: const ValueKey('home-brands'),
              title: _t('brands_title'),
              seeAllLabel: _t('see_all'),
              brands: data.brands,
              onSeeAll: widget.onOpenBrands,
              onOpenBrand: widget.onOpenBrand,
            ),
          ],
        ],
      ),
    );
  }
}
