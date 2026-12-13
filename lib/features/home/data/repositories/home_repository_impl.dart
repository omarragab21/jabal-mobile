import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/category_page_data.dart';
import '../../domain/entities/home_banner.dart';
import '../../domain/entities/home_data.dart';
import '../../domain/entities/news_item.dart';
import '../../domain/entities/offer.dart';
import '../../domain/entities/product.dart';
import '../../domain/entities/product_category.dart';
import '../../domain/entities/support_contact.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote);

  final HomeRemoteDataSource _remote;

  @override
  Future<Result<HomeData>> getHome(String languageCode) => guard(() async {
    // Future.wait rethrows the first failure as-is, so `guard` can map it.
    final results = await Future.wait<Object?>([
      _remote.fetchNews(languageCode),
      _remote.fetchBanners(languageCode),
      _remote.fetchCategories(languageCode),
      _remote.fetchProducts(languageCode),
      // A failing offers list must not take the home page down.
      _remote
          .fetchOffers(languageCode)
          .then<List<Offer>>((offers) => offers)
          .onError<AppException>((_, _) => const <Offer>[]),
      // Brands are an extra row: failing must not take the home page down.
      _remote
          .fetchBrands(languageCode)
          .then<List<Brand>>((brands) => brands)
          .onError<AppException>((_, _) => const <Brand>[]),
      // The same for the news bar lines.
      _remote
          .fetchNewsLines(languageCode)
          .then<List<String>>((lines) => lines)
          .onError<AppException>((_, _) => const <String>[]),
    ]);
    final news = results[0]! as List<NewsItem>;
    final banners = results[1]! as List<HomeBanner>;
    final categories = results[2]! as List<ProductCategory>;
    final products = results[3]! as List<Product>;
    final sortedBanners = [...banners]
      ..sort((a, b) => a.order.compareTo(b.order));
    final offers = results[4]! as List<Offer>;
    final brands = results[5]! as List<Brand>;
    final byId = {for (final product in products) product.id: product};
    final active = [
      for (final product in products)
        if (product.isActive) product,
    ];
    return HomeData(
      news: news,
      newsLines: results[6]! as List<String>,
      offers: [
        for (final offer in offers)
          if (_offerProducts(offer, byId) case final items
              when items.isNotEmpty)
            offer.withProducts(items),
      ],
      banners: sortedBanners,
      brands: brands,
      categories: categories,
      sections: HomeData.sectionsOf(categories, active),
      products: active,
    );
  });

  /// The catalogue's copy of each product of the offer, or the short copy the
  /// offer carries; inactive products are left out.
  static List<Product> _offerProducts(Offer offer, Map<int, Product> byId) {
    final copies = {for (final product in offer.products) product.id: product};
    return [
      for (final id in offer.productIds)
        if (byId[id] ?? copies[id] case final product? when product.isActive)
          product,
    ];
  }

  @override
  Future<Result<String>> getNewsBlocks(String id, String languageCode) =>
      guard(() => _remote.fetchNewsBlocks(id, languageCode));

  @override
  Future<Result<SupportContact>> getSupportContact() =>
      guard(_remote.fetchSupportContact);

  @override
  Future<Result<List<ProductCategory>>> getCategories(String languageCode) =>
      guard(() => _remote.fetchCategories(languageCode));

  @override
  Future<Result<CategoryPageData>> getCategoryPage(
    int categoryId,
    String languageCode,
  ) => guard(() async {
    final results = await Future.wait<Object?>([
      _remote.fetchCategories(languageCode),
      _remote.fetchProducts(languageCode),
    ]);
    final categories = results[0]! as List<ProductCategory>;
    final products = results[1]! as List<Product>;
    ProductCategory? category;
    for (final root in categories) {
      category = root.find(categoryId);
      if (category != null) break;
    }
    if (category == null) throw const NotFoundException();
    final ids = category.allIds;
    return CategoryPageData(
      category: category,
      products: [
        for (final product in products)
          if (product.isActive && ids.contains(product.categoryId)) product,
      ],
    );
  });

  @override
  Future<Result<List<Brand>>> getBrands(String languageCode) =>
      guard(() => _remote.fetchBrands(languageCode));

  @override
  Future<Result<CategoryPageData>> getBrandPage(
    int brandId,
    String languageCode,
  ) => guard(() async {
    final results = await Future.wait<Object?>([
      _remote.fetchBrands(languageCode),
      _remote.fetchProducts(languageCode),
    ]);
    final brands = results[0]! as List<Brand>;
    final products = results[1]! as List<Product>;
    final brand = brands.where((b) => b.id == brandId).firstOrNull;
    if (brand == null) throw const NotFoundException();
    return CategoryPageData(
      // a brand page is a category page without sub-categories
      category: ProductCategory(
        id: brand.id,
        name: brand.name,
        imageUrl: brand.logoUrl,
      ),
      products: [
        for (final product in products)
          if (product.isActive && product.brandId == brandId) product,
      ],
    );
  });

  @override
  Future<Result<List<Product>>> searchProducts(
    String query,
    String languageCode,
  ) => guard(() => _remote.fetchProducts(languageCode, search: query));
}
