import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/support_contact.dart';
import '../models/home_banner_model.dart';
import '../models/news_item_model.dart';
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
