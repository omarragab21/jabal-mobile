import 'dart:convert';

import 'package:dr_jabel/core/appearance/app_appearance.dart';
import 'package:dr_jabel/core/appearance/appearance_controller.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/theme/app_colors.dart';
import 'package:dr_jabel/core/utils/mobile_settings.dart';
import 'package:dr_jabel/features/home/domain/entities/home_data.dart';
import 'package:dr_jabel/features/home/domain/entities/product.dart';
import 'package:dr_jabel/features/home/domain/entities/product_category.dart';
import 'package:dr_jabel/features/product_details/data/models/product_details_model.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

StoreContent _store(Map<String, dynamic> settings) =>
    AppAppearance.fromSettings(settings).store;

Product _product(int id, int category, {bool featured = false}) => Product(
  id: id,
  name: 'p$id',
  categoryId: category,
  categoryName: 'c$category',
  price: 10,
  finalPrice: 10,
  isFeatured: featured,
);

void main() {
  group('the app\'s value wins over the website\'s', () {
    test('an empty app value keeps the website\'s', () {
      final merged = mobileFirst({
        'primary_color': '#111111',
        'mobile_primary_color': '#222222',
        'logo': 'https://a.example/web.png',
        'mobile_logo': ' ',
      });
      expect(merged['primary_color'], '#222222');
      expect(merged['logo'], 'https://a.example/web.png');
    });

    test('what is shared is never overridden', () {
      final merged = mobileFirst({
        'site_name_ar': 'المتجر',
        'mobile_site_name_ar': 'قديم',
        'support_phone': '0790000000',
        'mobile_support_phone': '0781111111',
        'legal_pages': 'web',
        'mobile_legal_pages': 'old',
      });
      expect(merged['site_name_ar'], 'المتجر');
      expect(merged['support_phone'], '0790000000');
      expect(merged['legal_pages'], 'web');
    });
  });

  group('the store content', () {
    test('nothing saved means the app\'s own look', () {
      const content = StoreContent();
      expect(_store(const {}), content);
      expect(content.productTabs, StoreContent.defaultTabs);
      expect(content.homeLists, isEmpty);
    });

    test('broken values are ignored, never thrown', () {
      final store = _store({
        'mobile_home_product_sections': '{not json',
        'product_tabs': [
          {'source': 'nope'},
        ],
        'primary_color': 'green',
        'logo': 'logo.png',
        'about_hero_image': '/storage/x.png',
      });
      expect(store, const StoreContent());
    });

    test('lists are read from text or JSON, inactive left out', () {
      final sections = [
        {'source': 'featured', 'title_ar': 'مختارات', 'limit': '2'},
        {'source': 'category', 'category_id': '5', 'is_active': true},
        {'source': 'category'},
        {'source': 'new_arrivals', 'is_active': false},
      ];
      for (final value in [sections, jsonEncode(sections)]) {
        final lists = _store({'mobile_home_product_sections': value}).homeLists;
        expect(lists.map((l) => l.source), ['featured', 'category']);
        expect(lists.first.limit, 2);
        expect(lists.last.categoryId, 5);
      }
    });

    test('the website\'s home lists change nothing until the app page is '
        'saved', () {
      final store = _store({
        'home_product_sections': [
          {'source': 'featured'},
        ],
      });
      expect(store.homeLists, isEmpty);
    });

    test('tabs keep the dashboard\'s order and names', () {
      final tabs = _store({
        'mobile_product_tabs': [
          {'source': 'shipping', 'title_ar': 'التوصيل'},
          {'source': 'overview'},
          {'source': 'overview'},
        ],
        'product_tabs': [
          {'source': 'specs'},
        ],
      }).productTabs;
      expect(tabs.map((t) => t.source), [
        ProductTabSource.shipping,
        ProductTabSource.overview,
      ]);
      expect(tabs.first.title.of('en'), 'التوصيل');
    });

    test(
      'the colour is applied from the kept copy and reset without one',
      () async {
        SharedPreferences.setMockInitialValues({
          StorageKeys.appearance: jsonEncode({'primary_color': '#112233'}),
        });
        final storage = await SharedPrefsStorage.create();
        final controller = AppearanceController(
          storage,
          fetch: () async => {
            'data': {'mobile_primary_color': '#445566'},
          },
        );
        expect(AppColors.primary, const Color(0xFF112233));
        await controller.refresh();
        expect(AppColors.primary, const Color(0xFF445566));
        controller.value = AppAppearance.defaults;
        expect(AppColors.primary, AppColors.brand);
      },
    );
  });

  group('home lists', () {
    final data = HomeData(
      categories: const [
        ProductCategory(
          id: 1,
          name: 'فيتامينات',
          subCategories: [ProductCategory(id: 11, name: 'د')],
        ),
      ],
      products: [
        _product(1, 1, featured: true),
        _product(2, 11),
        _product(3, 9, featured: true),
      ],
    );
    String defaultTitle(String source) => source;

    test('featured, newest and a category, each limited and titled', () {
      final rows = data.listsOf(
        const [
          HomeList(source: 'featured', title: Bilingual('مختارات'), limit: 1),
          HomeList(source: 'new_arrivals', title: Bilingual()),
          HomeList(source: 'category', title: Bilingual(), categoryId: 1),
        ],
        languageCode: 'ar',
        defaultTitle: defaultTitle,
      );
      expect(rows.map((r) => r.title), [
        'مختارات',
        'new_arrivals',
        'فيتامينات',
      ]);
      expect(rows[0].products.map((p) => p.id), [1]);
      expect(rows[1].products.map((p) => p.id), [3, 2, 1]);
      expect(rows[2].products.map((p) => p.id), [1, 2]);
    });

    test('a list with no products is left out', () {
      expect(
        data.listsOf(
          const [
            HomeList(source: 'category', title: Bilingual(), categoryId: 77),
          ],
          languageCode: 'ar',
          defaultTitle: defaultTitle,
        ),
        isEmpty,
      );
    });
  });

  group('the product\'s extra details', () {
    final product = ProductDetailsModel.fromJson(const {
      'id': 5,
      'name': 'x',
      'price': '20.00',
      'final_price': '15.00',
      'number': 3,
      'brand': {'id': 1, 'name': 'ناو', 'logo_url': ''},
      'rating': '4.5',
      'reviews_count': 2,
      'offer': {'name': 'عرض'},
      'key_features': '- أول\n\n• ثاني\r\n',
      'tips': null,
      'shipping_info': 'سريع',
      'attributes': {
        'النكهة': [
          {'id': 1, 'name': 'برتقال'},
        ],
      },
    }, 'ar');

    test('are read one note per line', () {
      expect(product.features, ['أول', 'ثاني']);
      expect(product.usage, isEmpty);
      expect(product.shippingNotes, ['سريع']);
      expect(product.brandName, 'ناو');
      expect(product.rating, 4.5);
      expect(product.reviewsCount, 2);
      expect(product.offerName, 'عرض');
      expect(product.discountPercent, 25);
      expect(product.attributes.single.name, 'النكهة');
    });
  });
}
