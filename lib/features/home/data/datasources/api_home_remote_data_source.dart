import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/support_contact.dart';
import '../models/brand_model.dart';
import '../models/home_banner_model.dart';
import '../models/news_item_model.dart';
import '../models/offer_model.dart';
import '../models/product_category_model.dart';
import '../models/support_contact_model.dart';
import '../models/product_model.dart';
import 'home_remote_data_source.dart';

/// Real backend implementation: the same `/v1/mobile` endpoints the website
/// uses.
class ApiHomeRemoteDataSource implements HomeRemoteDataSource {
  const ApiHomeRemoteDataSource(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> _get(
    String path,
    String? languageCode, [
    Map<String, dynamic>? query,
  ]) async => JsonReader.map(
    await _client.get(
      path,
      queryParameters: query,
      // No language named: the client adds the app's current one.
      headers: languageCode == null ? null : {'Accept-Language': languageCode},
    ),
  );

  @override
  Future<SupportContact> fetchSupportContact() async {
    final json = await _get('/v1/mobile/settings', null);
    final contact = SupportContactModel.tryFromSettings(
      JsonReader.map(json['data']),
    );
    if (contact == null) throw const NotFoundException();
    return contact;
  }

  /// The dashboard's news bar module: `GET /v1/mobile/new-paper-lines`, the
  /// lines the website shows too. A 404 is simply no lines.
  @override
  Future<List<String>> fetchNewsLines(String languageCode) async {
    try {
      final json = await _get('/v1/mobile/new-paper-lines', languageCode);
      return [
        for (final line in JsonReader.mapList(json['data']))
          if (JsonReader.boolean(line['is_active'], true))
            if (JsonReader.translated(line, 'description', languageCode)
                case final text when text.isNotEmpty)
              text,
      ];
    } on NotFoundException {
      return const [];
    }
  }

  /// The news come from the blog: `GET /v1/mobile/blog-posts`, answered in
  /// the language of the header. News never stop the home page: a 404 is
  /// simply no news.
  @override
  Future<List<NewsItemModel>> fetchNews(String languageCode) async {
    try {
      final json = await _get('/v1/mobile/blog-posts', languageCode, {
        'page': 1,
        'per_page': 12,
      });
      return NewsItemModel.publishedList(
        json['data'],
        languageCode: languageCode,
      );
    } on NotFoundException {
      return const [];
    }
  }

  /// Only the post's own page (`/blog-posts/{id}`) carries the blocks.
  @override
  Future<String> fetchNewsBlocks(String id, String languageCode) async {
    final json = await _get(
      '/v1/mobile/blog-posts/${Uri.encodeComponent(id)}',
      languageCode,
    );
    return NewsItemModel.blocksHtml(JsonReader.map(json['data'])['blocks']);
  }

  /// Like the news, offers never stop the home page: a 404 is no offers.
  @override
  Future<List<OfferModel>> fetchOffers(String languageCode) async {
    try {
      final json = await _get('/v1/mobile/offers', languageCode);
      return OfferModel.runningList(json['data'], languageCode);
    } on NotFoundException {
      return const [];
    }
  }

  @override
  Future<List<HomeBannerModel>> fetchBanners(String languageCode) async {
    final json = await _get('/v1/mobile/sliders', languageCode, {
      'is_active': 1,
    });
    return [
      for (final item in JsonReader.mapList(json['data']))
        if (HomeBannerModel.isVisible(item))
          HomeBannerModel.fromJson(item, languageCode),
    ];
  }

  @override
  Future<List<ProductCategoryModel>> fetchCategories(
    String languageCode,
  ) async {
    final items = await fetchAllPages(
      _client,
      '/v1/mobile/categories',
      query: {'is_active': 1},
      headers: {'Accept-Language': languageCode},
    );
    return [
      for (final item in items)
        ProductCategoryModel.fromJson(item, languageCode),
    ];
  }

  /// `GET /v1/mobile/brands`, only the brands that have products. A 404 (a
  /// backend without brands) is simply no brands.
  @override
  Future<List<BrandModel>> fetchBrands(String languageCode) async {
    try {
      final items = await fetchAllPages(
        _client,
        '/v1/mobile/brands',
        query: {'with_products_only': 1},
        headers: {'Accept-Language': languageCode},
      );
      return BrandModel.visibleList(items, languageCode);
    } on NotFoundException {
      return const [];
    }
  }

  @override
  Future<List<ProductModel>> fetchProducts(
    String languageCode, {
    String? search,
  }) async {
    final items = await fetchAllPages(
      _client,
      '/v1/mobile/products/all-products',
      query: {
        'is_active': 1,
        if (search != null && search.isNotEmpty) 'search': search,
      },
      headers: {'Accept-Language': languageCode},
    );
    return [
      for (final item in items) ProductModel.fromJson(item, languageCode),
    ];
  }
}
