import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/platform/link_opener.dart';
import '../../core/utils/result.dart';
import '../cart/domain/usecases/add_to_cart.dart';
import '../cart/domain/usecases/watch_cart_count.dart';
import 'data/datasources/home_remote_data_source.dart';
import 'data/datasources/wishlist_remote_data_source.dart';
import 'data/repositories/home_repository_impl.dart';
import 'domain/entities/category_page_data.dart';
import 'domain/entities/product_category.dart';
import 'domain/repositories/home_repository.dart';
import 'domain/usecases/contact_support.dart';
import 'domain/entities/brand.dart';
import 'domain/usecases/get_brands.dart';
import 'domain/usecases/get_category_page.dart';
import 'domain/usecases/get_home_data.dart';
import 'domain/usecases/get_news_blocks.dart';
import 'domain/usecases/search_products.dart';
import 'presentation/cubit/brands_cubit.dart';
import 'presentation/cubit/category_cubit.dart';
import 'presentation/cubit/favorites_cubit.dart';
import 'presentation/cubit/home_cubit.dart';
import 'presentation/pages/brands_page.dart';
import 'presentation/pages/category_args.dart';
import 'presentation/pages/category_page.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/widgets/product_tile.dart';

/// Wires the home feature and its category pages.
class HomeModule {
  HomeModule({
    required AddToCart addToCart,
    required WatchCartCount watchCartCount,
    required HomeRemoteDataSource remote,
    required WishlistRemoteDataSource wishlist,
    LinkOpener? linkOpener,
    this.animations = true,
  }) : _linkOpener = linkOpener ?? const UrlLauncherLinkOpener(),
       _addToCart = addToCart,
       _watchCartCount = watchCartCount,
       _repository = HomeRepositoryImpl(remote),
       _favorites = FavoritesCubit(wishlist);

  final LinkOpener _linkOpener;
  final AddToCart _addToCart;
  final WatchCartCount _watchCartCount;
  final HomeRepository _repository;

  /// One favourites list for the home page and every category page.
  final FavoritesCubit _favorites;

  /// The catalogue, for the features that show the same products.
  HomeRepository get repository => _repository;

  /// The shared favourites.
  FavoritesCubit get favorites => _favorites;

  /// False stops the news bar and banner auto-play (tests).
  final bool animations;

  /// The shop's product search, for the search screen.
  SearchProducts get searchProducts => SearchProducts(_repository);

  /// "Ask the pharmacist": a WhatsApp chat with the support team.
  ContactSupport get contactSupport => ContactSupport(_repository, _linkOpener);

  Widget page({
    VoidCallback? onOpenCategories,
    ValueChanged<ProductCategory>? onOpenCategory,
    VoidCallback? onOpenBrands,
    ValueChanged<Brand>? onOpenBrand,
    ProductOpener? onOpenProduct,
    VoidCallback? onOpenSearch,
    Widget Function(Widget below)? deliveryHeaderBuilder,
    Widget? belowBanner,
    VoidCallback? onRefresh,
  }) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _favorites),
      BlocProvider(
        create: (_) => HomeCubit(
          getHomeData: GetHomeData(_repository),
          getNewsBlocks: GetNewsBlocks(_repository),
          addToCart: _addToCart,
          contactSupport: contactSupport,
        ),
      ),
    ],
    child: HomePage(
      animations: animations,
      onOpenCategories: onOpenCategories,
      onOpenCategory: onOpenCategory,
      onOpenBrands: onOpenBrands,
      onOpenBrand: onOpenBrand,
      onOpenProduct: onOpenProduct,
      onOpenSearch: onOpenSearch,
      deliveryHeaderBuilder: deliveryHeaderBuilder,
      belowBanner: belowBanner,
      onRefresh: onRefresh,
    ),
  );

  /// The page of a section; its chips filter the products in place.
  /// [onOpenCart] jumps to the cart tab.
  Widget categoryPage(
    CategoryArgs args, {
    required ValueChanged<BuildContext> onOpenCart,
    ProductOpener? onOpenProduct,
  }) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _favorites),
      BlocProvider(
        create: (_) => CategoryCubit(
          categoryId: args.categoryId,
          getCategoryPage: GetCategoryPage(_repository).call,
          addToCart: _addToCart,
          watchCartCount: _watchCartCount,
        ),
      ),
    ],
    child: CategoryPage(onOpenCart: onOpenCart, onOpenProduct: onOpenProduct),
  );

  /// The products the customer hearted, as a category page without chips.
  /// The list is read again on open; un-hearting keeps a product on screen
  /// until the next visit, so a slip of the finger is easy to undo.
  Widget favoritesPage({
    required ValueChanged<BuildContext> onOpenCart,
    ProductOpener? onOpenProduct,
  }) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _favorites),
      BlocProvider(
        create: (_) => CategoryCubit(
          categoryId: 0,
          getCategoryPage: (_, languageCode) => _favoritesPage(languageCode),
          addToCart: _addToCart,
          watchCartCount: _watchCartCount,
        ),
      ),
    ],
    child: CategoryPage(
      onOpenCart: onOpenCart,
      onOpenProduct: onOpenProduct,
      emptyTextKey: 'empty_favorites',
    ),
  );

  Future<Result<CategoryPageData>> _favoritesPage(String languageCode) async {
    await _favorites.load();
    final ids = _favorites.state;
    final all = await _repository.searchProducts('', languageCode);
    return all.when(
      success: (products) => Success(
        CategoryPageData(
          category: ProductCategory(id: 0, name: 'account.favorites'.tr()),
          products: [
            for (final product in products)
              if (product.isActive && ids.contains(product.id)) product,
          ],
        ),
      ),
      failure: Err.new,
    );
  }

  /// Every brand as a grid of logos.
  Widget brandsPage({
    required ValueChanged<BuildContext> onOpenCart,
    void Function(BuildContext context, Brand brand)? onOpenBrand,
  }) => BlocProvider(
    create: (_) => BrandsCubit(
      getBrands: GetBrands(_repository),
      watchCartCount: _watchCartCount,
    ),
    child: BrandsPage(onOpenCart: onOpenCart, onOpenBrand: onOpenBrand),
  );

  /// A brand's products: the category page without chips.
  Widget brandPage(
    BrandArgs args, {
    required ValueChanged<BuildContext> onOpenCart,
    ProductOpener? onOpenProduct,
  }) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _favorites),
      BlocProvider(
        create: (_) => CategoryCubit(
          categoryId: args.brandId,
          getCategoryPage: GetBrandPage(_repository).call,
          addToCart: _addToCart,
          watchCartCount: _watchCartCount,
        ),
      ),
    ],
    child: CategoryPage(
      onOpenCart: onOpenCart,
      onOpenProduct: onOpenProduct,
      emptyTextKey: 'empty_brand',
    ),
  );
}
