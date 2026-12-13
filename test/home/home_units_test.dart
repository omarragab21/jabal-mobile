import '../fakes/fake_api_client.dart';
import 'package:dr_jabel/features/home/data/models/offer_model.dart';
import 'package:dr_jabel/features/home/data/datasources/api_home_remote_data_source.dart';
import '../fakes/fake_account.dart';
import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/error/failures.dart';
import 'package:dr_jabel/core/platform/link_opener.dart';
import 'package:dr_jabel/core/utils/result.dart';
import '../fakes/mock_cart_repository.dart';
import 'package:dr_jabel/features/cart/domain/usecases/add_to_cart.dart';
import 'package:dr_jabel/features/cart/domain/usecases/watch_cart_count.dart';
import 'package:dr_jabel/features/home/data/datasources/home_remote_data_source.dart';
import '../fakes/mock_home_remote_data_source.dart';
import 'package:dr_jabel/features/home/data/models/brand_model.dart';
import 'package:dr_jabel/features/home/data/models/home_banner_model.dart';
import 'package:dr_jabel/features/home/data/models/news_item_model.dart';
import 'package:dr_jabel/features/home/data/models/product_category_model.dart';
import 'package:dr_jabel/features/home/data/models/product_model.dart';
import 'package:dr_jabel/features/home/data/repositories/home_repository_impl.dart';
import 'package:dr_jabel/features/home/domain/entities/category_page_data.dart';
import 'package:dr_jabel/features/home/domain/entities/home_data.dart';
import 'package:dr_jabel/features/home/domain/entities/news_item.dart';
import 'package:dr_jabel/features/home/domain/entities/product.dart';
import 'package:dr_jabel/features/home/domain/entities/support_contact.dart';
import 'package:dr_jabel/features/home/domain/usecases/contact_support.dart';
import 'package:dr_jabel/features/home/domain/entities/product_category.dart';
import 'package:dr_jabel/features/home/domain/repositories/home_repository.dart';
import 'package:dr_jabel/features/home/domain/usecases/get_category_page.dart';
import 'package:dr_jabel/features/home/domain/usecases/get_home_data.dart';
import 'package:dr_jabel/features/home/domain/usecases/search_products.dart';
import 'package:dr_jabel/features/home/presentation/cubit/category_cubit.dart';
import 'package:dr_jabel/features/home/presentation/cubit/category_state.dart';
import 'package:dr_jabel/features/home/presentation/cubit/favorites_cubit.dart';
import 'package:dr_jabel/features/home/presentation/cubit/home_cubit.dart';
import 'package:dr_jabel/features/home/presentation/cubit/home_state.dart';
import 'package:flutter_test/flutter_test.dart';

const _fast = MockHomeRemoteDataSource(latency: Duration.zero);

class _NoopOpener implements LinkOpener {
  @override
  Future<bool> open(Uri uri) async => true;
}

/// The real API product (id 6), trimmed.
const Map<String, dynamic> _apiProduct = {
  'id': 6,
  'category_id': 64,
  'price': 6.5,
  'discount_price': null,
  'final_price': 6.5,
  'has_discount': false,
  'number': 118,
  'is_active': true,
  'is_featured': true,
  'attributes': {
    'اللون': [
      {'id': 2, 'name': 'أحمر', 'value_code': '#ab1717'},
    ],
    'الحجم': [
      {'id': 1, 'name': '50 مل', 'value_code': null},
    ],
  },
  'name': 'فيتامين سي',
  'translations': {
    'en': {'name': 'Vitamin C'},
    'ar': {'name': 'فيتامين سي'},
  },
  'images': [
    {
      'id': 6,
      'image_url': 'https://x/full.jpg',
      'thumb_url': 'https://x/t.jpg',
    },
  ],
  'category': {
    'id': 64,
    'name': 'الفيتامينات',
    'translations': {
      'en': {'name': 'Vitamins'},
      'ar': {'name': 'الفيتامينات'},
    },
  },
};

class _FailingRemote implements HomeRemoteDataSource {
  @override
  Future<SupportContact> fetchSupportContact() =>
      Future.error(const NetworkException());

  @override
  Future<List<HomeBannerModel>> fetchBanners(String languageCode) async => [];
  @override
  Future<List<ProductCategoryModel>> fetchCategories(String languageCode) =>
      Future.error(const NetworkException());
  @override
  Future<List<NewsItemModel>> fetchNews(String languageCode) async => [];
  @override
  Future<List<String>> fetchNewsLines(String languageCode) async => [];
  @override
  Future<String> fetchNewsBlocks(String id, String languageCode) async => '';
  @override
  Future<List<OfferModel>> fetchOffers(String languageCode) async => [];
  @override
  Future<List<BrandModel>> fetchBrands(String languageCode) async => [];
  @override
  Future<List<ProductModel>> fetchProducts(
    String languageCode, {
    String? search,
  }) => Future.error(const NetworkException());
}

HomeCubit _cubit(HomeRemoteDataSource remote, {MockCartRepository? cart}) {
  final repository = HomeRepositoryImpl(remote);
  return HomeCubit(
    getHomeData: GetHomeData(repository),
    addToCart: AddToCart(cart ?? MockCartRepository()),
    contactSupport: ContactSupport(repository, _NoopOpener()),
  );
}

void main() {
  group('ProductModel', () {
    test('reads the API shape in the requested language', () {
      final ar = ProductModel.fromJson(_apiProduct, 'ar');
      expect(ar.id, 6);
      expect(ar.name, 'فيتامين سي');
      expect(ar.categoryId, 64);
      expect(ar.categoryName, 'الفيتامينات');
      expect(ar.price, 6.5);
      expect(ar.hasDiscount, isFalse);
      expect(ar.oldPrice, isNull);
      expect(ar.imageUrl, 'https://x/t.jpg');
      expect(ar.stock, 118);
      expect(ar.inStock, isTrue);
      expect(ar.isFeatured, isTrue);
      // the colour option is skipped: the size is the label
      expect(ar.sizeLabel, '50 مل');

      final en = ProductModel.fromJson(_apiProduct, 'en');
      expect(en.name, 'Vitamin C');
      expect(en.categoryName, 'Vitamins');
    });

    test('discount: old price and percent', () {
      final p = ProductModel.fromJson({
        ..._apiProduct,
        'price': 5,
        'discount_price': 4.25,
        'final_price': 4.25,
      }, 'ar');
      expect(p.hasDiscount, isTrue);
      expect(p.finalPrice, 4.25);
      expect(p.oldPrice, 5);
      expect(p.discountPercent, 15);
    });

    test('survives loose and broken payloads', () {
      final p = ProductModel.fromJson({
        'id': '9',
        'price': '12.50',
        'final_price': '99', // above the list price: ignored
        'attributes': <dynamic>[], // the API sends [] when there are none
        'images': null,
        'is_active': '0',
        'name': 'Only name',
      }, 'en');
      expect(p.id, 9);
      expect(p.price, 12.5);
      expect(p.finalPrice, 12.5);
      expect(p.hasDiscount, isFalse);
      expect(p.attributes, isEmpty);
      expect(p.sizeLabel, isNull);
      expect(p.imageUrl, isNull);
      expect(p.isActive, isFalse);
      expect(p.inStock, isFalse);
      expect(p.name, 'Only name');
      expect(p.categoryName, '');
    });

    test('a missing translation falls back to the other language', () {
      final p = ProductModel.fromJson({
        'id': 1,
        'price': 1,
        'translations': {
          'ar': {'name': 'عربي فقط'},
        },
      }, 'en');
      expect(p.name, 'عربي فقط');
    });
  });

  group('language header on the home endpoints', () {
    for (final code in ['ar', 'en']) {
      test('banners, categories, products and news send "$code"', () async {
        final client = FakeApiClient(
          (_) => {
            'data': [],
            'meta': {'last_page': 1},
          },
        );
        final remote = ApiHomeRemoteDataSource(client);
        await remote.fetchBanners(code);
        await remote.fetchCategories(code);
        await remote.fetchProducts(code);
        await remote.fetchNews(code);
        expect(client.calls, hasLength(4));
        for (final call in client.calls) {
          expect(call.headers?['Accept-Language'], code, reason: call.path);
        }
      });
    }

    test('the support contact leaves the language to the client', () async {
      final client = FakeApiClient(
        (_) => {
          'data': {'whatsapp': 'https://wa.me/966500000000'},
        },
      );
      await ApiHomeRemoteDataSource(client).fetchSupportContact();
      expect(client.calls.single.headers, isNull);
    });
  });

  group('news from the API', () {
    test('the bar\'s lines are the news bar module\'s active ones', () async {
      final client = FakeApiClient(
        (_) => {
          'data': [
            {
              'id': 2,
              'description': 'عرض الشتاء',
              'is_active': true,
              'translations': {
                'en': {'description': 'Winter offer'},
              },
            },
            {'id': 3, 'description': 'مخفي', 'is_active': false},
            {'id': 4, 'description': '  ', 'is_active': true},
          ],
        },
      );
      final remote = ApiHomeRemoteDataSource(client);
      expect(await remote.fetchNewsLines('ar'), ['عرض الشتاء']);
      expect(await remote.fetchNewsLines('en'), ['Winter offer']);
      expect(client.calls.first.path, '/v1/mobile/new-paper-lines');
    });

    test('asks /v1/mobile/blog-posts, not the settings', () async {
      final client = FakeApiClient(
        (_) => {
          'data': [
            {'id': 1, 'slug': 'khabar', 'title_ar': 'خبر'},
          ],
        },
      );
      final news = await ApiHomeRemoteDataSource(client).fetchNews('ar');
      expect(client.calls.single.path, '/v1/mobile/blog-posts');
      expect(news.single.localize('ar').title, 'خبر');
    });

    test('reads the live one-language shape in each language', () async {
      Map<String, dynamic> live(String title) => {
        'id': 1,
        'slug': 'vitamin-d',
        'title': title,
        'excerpt': 'ex $title',
        'formatted_body': '<p>body $title</p>',
        'featured_image_url': 'https://x.test/vitamin-d.png',
        'published_at': '2026-11-27T02:03:36+00:00',
        'is_featured': true,
      };
      for (final (code, title) in [('ar', 'فيتامين د'), ('en', 'Vitamin D')]) {
        final client = FakeApiClient(
          (_) => {
            'data': [live(title)],
          },
        );
        final news = await ApiHomeRemoteDataSource(client).fetchNews(code);
        final shown = news.single.localize(code);
        expect(client.calls.single.headers?['Accept-Language'], code);
        expect(shown.title, title);
        expect(shown.excerpt, 'ex $title');
        expect(shown.content, '<p>body $title</p>');
        expect(shown.fallback, isFalse);
        expect(news.single.coverImage, 'https://x.test/vitamin-d.png');
        expect(news.single.publishedAt, '2026-11-27');
      }
    });

    test('404: no news, no error', () async {
      final client = FakeApiClient((_) => throw const NotFoundException());
      expect(await ApiHomeRemoteDataSource(client).fetchNews('ar'), isEmpty);
    });

    test('any other failure still fails', () async {
      final client = FakeApiClient((_) => throw const NetworkException());
      expect(
        ApiHomeRemoteDataSource(client).fetchNews('ar'),
        throwsA(isA<NetworkException>()),
      );
    });
  });

  group('NewsItemModel (the website blog model)', () {
    Map<String, dynamic> post(String id, Map<String, dynamic> extra) => {
      'id': id,
      'slug': 's-$id',
      'status': 'published',
      'title_ar': 'عنوان',
      'title_en': 'Title',
      ...extra,
    };

    test('normalizes a post like normalizePost', () {
      final item = NewsItemModel.fromJson({
        'id': 7,
        'slug': '  hello ',
        'status': 'weird',
        'published_at': '2026-12-02T10:00:00Z',
        'cover_image_url': 'https://x.test/a.jpg',
        'title_ar': ' خبر ',
        'content_ar': '<p>a</p>',
      });
      expect(item.id, '7');
      expect(item.slug, 'hello');
      expect(item.published, isTrue);
      expect(item.publishedAt, '2026-12-02');
      expect(item.coverImage, 'https://x.test/a.jpg');
      expect(item.titleAr, 'خبر');
      expect(item.titleEn, '');
      expect(NewsItemModel.fromJson({'status': 'draft'}).published, isFalse);
      // an unsafe cover_image is not replaced by cover_image_url (as on the web)
      expect(
        NewsItemModel.fromJson({
          'cover_image': 'javascript:alert(1)',
          'cover_image_url': 'https://x.test/a.jpg',
        }).coverImage,
        '',
      );
      expect(
        NewsItemModel.fromJson({'cover_image': '//evil.test/x'}).coverImage,
        '',
      );
      expect(
        NewsItemModel.fromJson({'cover_image': '/storage/a.jpg'}).coverImage,
        '/storage/a.jpg',
      );
      expect(NewsItemModel.fromJson({'published_at': 'soon'}).publishedAt, '');
    });

    test(
      'publishedList: published, with id+slug, not future, newest first',
      () {
        final list = NewsItemModel.publishedList([
          post('old', {'published_at': '2026-01-01'}),
          post('new', {'published_at': '2026-12-01'}),
          post('draft', {'status': 'draft'}),
          post('future', {'published_at': '2027-01-01'}),
          post('noslug', {'slug': ''}),
          {'slug': 'no-id', 'title_ar': 'x'},
          post('undated', {}),
        ], today: '2026-12-06');
        expect(list.map((p) => p.id), ['new', 'old', 'undated']);
      },
    );

    test('garbage gives no news', () {
      expect(NewsItemModel.publishedList('not a list'), isEmpty);
      expect(NewsItemModel.publishedList(null), isEmpty);
    });

    test('localize picks the language and falls back', () {
      const both = NewsItem(
        id: '1',
        titleAr: 'عربي',
        titleEn: 'English',
        excerptAr: 'مقتطف',
        contentAr: '<p>مرحبا</p>',
      );
      final ar = both.localize('ar');
      expect(ar.title, 'عربي');
      expect(ar.excerpt, 'مقتطف');
      expect(ar.fallback, isFalse);
      final en = both.localize('en');
      expect(en.title, 'English');
      expect(en.excerpt, 'مقتطف'); // no English excerpt
      expect(en.content, '<p>مرحبا</p>');
      expect(en.contentLang, 'ar');
      expect(en.fallback, isTrue);

      const englishOnly = NewsItem(id: '2', contentEn: '<p>Hi</p>');
      final arReader = englishOnly.localize('ar');
      expect(arReader.contentLang, 'en');
      expect(arReader.fallback, isTrue);
      expect(englishOnly.localize('en').fallback, isFalse);
    });

    test('reading minutes, html text, date', () {
      expect(NewsItem.htmlText('<p>a&nbsp;b</p><p>c &amp; d</p>'), 'a b c & d');
      expect(NewsItem.readingMinutes(''), 1);
      expect(
        NewsItem.readingMinutes('<p>${List.filled(450, 'w').join(' ')}</p>'),
        2,
      );
      expect(NewsItem.formatDate('2026-12-02', 'en'), '2 December 2026');
      expect(NewsItem.formatDate('2026-12-02', 'ar'), '2 ديسمبر 2026');
      expect(NewsItem.formatDate('2026-13-02', 'en'), '');
      expect(NewsItem.formatDate('', 'ar'), '');
    });
  });

  test('HomeData.sectionsOf groups by category and drops empty ones', () {
    Product product(int id, int categoryId) => Product(
      id: id,
      name: 'p$id',
      categoryId: categoryId,
      categoryName: 'c$categoryId',
      price: 1,
      finalPrice: 1,
    );
    const categories = [
      ProductCategory(id: 2, name: 'two'),
      ProductCategory(id: 1, name: 'one'),
      ProductCategory(id: 3, name: 'empty'),
    ];
    final sections = HomeData.sectionsOf(categories, [
      product(10, 1),
      product(11, 2),
      product(12, 1),
    ]);
    expect(sections.map((s) => s.title), ['two', 'one']);
    expect(sections[1].products.map((p) => p.id), [10, 12]);
  });

  group('repository on the mock backend', () {
    const repository = HomeRepositoryImpl(_fast);

    test('home: news, banners, categories, sections', () async {
      final result = await repository.getHome('ar');
      final data = (result as Success<HomeData>).data;
      expect(data.news, hasLength(2)); // the draft is gone
      expect(data.banners.map((b) => b.order), [1, 2]);
      expect(data.categories, hasLength(8));
      expect(data.sections, hasLength(8));
      for (final section in data.sections) {
        expect(section.products, isNotEmpty);
        expect(
          section.products.every(
            (p) => section.category!.allIds.contains(p.categoryId),
          ),
          isTrue,
        );
      }
    });

    test('english texts', () async {
      final data = ((await repository.getHome('en')) as Success<HomeData>).data;
      expect(data.categories.first.name, 'Vitamins & supplements');
      final spray = data.sections
          .expand((s) => s.products)
          .firstWhere((p) => p.id == 101);
      expect(spray.name, 'Saline nasal spray');
      expect(spray.sizeLabel, '30 ml');
      expect(spray.finalPrice, 4.25);
      expect(spray.oldPrice, 5);
    });

    test('search matches either language and the category name', () async {
      Future<List<int>> ids(String q, String lang) async =>
          ((await repository.searchProducts(q, lang)) as Success<List<Product>>)
              .data
              .map((p) => p.id)
              .toList();
      expect(await ids('بخاخ', 'ar'), [101, 103]);
      expect(await ids('SPRAY', 'ar'), [101, 103]);
      // "Vitamins & supplements" is a category name; 104 and 120 match by name
      expect(await ids('vitamins', 'en'), [105, 120]);
      expect(await ids('vitamin', 'en'), [104, 105, 120]);
      expect(await ids('zzz', 'en'), isEmpty);
    });

    test('a failing call becomes a failure', () async {
      final result = await HomeRepositoryImpl(_FailingRemote()).getHome('ar');
      expect((result as Err<HomeData>).failure, isA<NetworkFailure>());
    });
  });

  test('SearchProducts ignores queries under two characters', () async {
    const search = SearchProducts(HomeRepositoryImpl(_fast));
    expect(
      ((await search(' ب ', 'ar')) as Success<List<Product>>).data,
      isEmpty,
    );
    expect(
      ((await search(' بخاخ ', 'ar')) as Success<List<Product>>).data,
      hasLength(2),
    );
  });

  group('HomeCubit', () {
    test('load -> ready; reload in another language', () async {
      final cubit = _cubit(_fast);
      expect(cubit.state.status, HomeStatus.loading);
      await cubit.load('ar');
      expect(cubit.state.status, HomeStatus.ready);
      expect(cubit.state.data.categories.first.name, 'الفيتامينات والمكملات');
      await cubit.load('en');
      expect(cubit.state.data.categories.first.name, 'Vitamins & supplements');
      await cubit.close();
    });

    test('load failure -> failed with the failure', () async {
      final cubit = _cubit(_FailingRemote());
      await cubit.load('ar');
      expect(cubit.state.status, HomeStatus.failed);
      expect(cubit.state.failure, isA<NetworkFailure>());
      await cubit.close();
    });

    test('add to cart reaches the cart', () async {
      final cart = MockCartRepository();
      final counts = <int>[];
      final sub = cart.watchItemCount().listen(counts.add);
      final cubit = _cubit(_fast, cart: cart);
      await cubit.load('ar');
      final product = cubit.state.data.sections.first.products.first;
      await cubit.addToCart(product);
      await cubit.addToCart(product);
      await pumpEventQueue();
      expect(counts, [0, 1, 2]);
      await sub.cancel();
      await cubit.close();
    });
  });

  test('FavoritesCubit toggles a product', () async {
    final favorites = FavoritesCubit(FakeWishlistRemote());
    const product = Product(
      id: 5,
      name: 'p',
      categoryId: 1,
      categoryName: 'c',
      price: 1,
      finalPrice: 1,
    );
    expect(favorites.isFavorite(product), isFalse);
    await favorites.toggleId(product.id);
    expect(favorites.isFavorite(product), isTrue);
    await favorites.toggleId(product.id);
    expect(favorites.isFavorite(product), isFalse);
    favorites.close();
  });

  group('categories with sub-categories', () {
    const repository = HomeRepositoryImpl(_fast);

    Future<CategoryPageData> page(int id, [String lang = 'ar']) async =>
        ((await repository.getCategoryPage(id, lang))
                as Success<CategoryPageData>)
            .data;

    test('the API nests sub_categories, ordered by sort_order', () async {
      final categories = await _fast.fetchCategories('ar');
      final vitamins = categories.firstWhere((c) => c.id == 64);
      expect(vitamins.subCategories.map((c) => c.id), [641, 642, 643, 644]);
      expect(vitamins.subCategories.first.parentId, 64);
      expect(vitamins.allIds, {64, 641, 642, 643, 644});
      expect(vitamins.find(643)?.name, 'فيتامينات ومناعة');
      expect(vitamins.find(12), isNull);
      expect(vitamins.find(641)!.hasSubCategories, isFalse);
    });

    test('inactive sub-categories are dropped', () {
      final category = ProductCategoryModel.fromJson({
        'id': 1,
        'name': 'root',
        'sub_categories': [
          {'id': 2, 'name': 'on', 'sort_order': 2, 'is_active': true},
          {'id': 3, 'name': 'off', 'is_active': false},
          {'id': 4, 'name': 'first', 'sort_order': 1},
        ],
      }, 'ar');
      expect(category.subCategories.map((c) => c.id), [4, 2]);
    });

    test('a root page has every product of its sub-categories', () async {
      final data = await page(64);
      expect(data.category.name, 'الفيتامينات والمكملات');
      expect(data.category.subCategories, hasLength(4));
      expect(data.products.map((p) => p.id), [104, 105, 106, 119, 120]);
    });

    test('a sub-category page has only its own products, no chips', () async {
      final data = await page(643);
      expect(data.category.hasSubCategories, isFalse);
      expect(data.products.map((p) => p.id), [105, 120]);
      expect(data.products.first.categoryName, 'فيتامينات ومناعة');
    });

    test('english names', () async {
      expect((await page(66, 'en')).category.name, 'Mother & baby');
    });

    test('unknown category -> NotFoundFailure', () async {
      final result = await repository.getCategoryPage(9999, 'ar');
      expect((result as Err<CategoryPageData>).failure, isA<NotFoundFailure>());
    });

    test('home sections include the sub-category products', () async {
      final data = ((await repository.getHome('ar')) as Success<HomeData>).data;
      final vitamins = data.sections.firstWhere((s) => s.category!.id == 64);
      expect(vitamins.products.map((p) => p.id), [104, 105, 106, 119, 120]);
    });

    test('CategoryCubit: load, language, failure, cart count', () async {
      final cart = MockCartRepository(initial: {1: 3});
      final repo = HomeRepositoryImpl(_fast);
      CategoryCubit make(HomeRepository r, int id) => CategoryCubit(
        categoryId: id,
        getCategoryPage: GetCategoryPage(r).call,
        addToCart: AddToCart(cart),
        watchCartCount: WatchCartCount(cart),
      );
      final cubit = make(repo, 642);
      expect(cubit.state.status, CategoryStatus.loading);
      await cubit.load('en');
      expect(cubit.state.status, CategoryStatus.ready);
      expect(cubit.state.data?.category.name, 'Vitamin C');
      expect(cubit.state.data?.products.map((p) => p.id), [104]);
      expect(cubit.state.cartCount, 3);
      await cubit.addToCart(cubit.state.data!.products.first);
      await pumpEventQueue();
      expect(cubit.state.cartCount, 4);
      await cubit.close();

      final missing = make(repo, 9999);
      await missing.load('ar');
      expect(missing.state.status, CategoryStatus.failed);
      expect(missing.state.failure, isA<NotFoundFailure>());
      await missing.close();

      final broken = make(HomeRepositoryImpl(_FailingRemote()), 64);
      await broken.load('ar');
      expect(broken.state.failure, isA<NetworkFailure>());
      await broken.close();
    });
  });
}
