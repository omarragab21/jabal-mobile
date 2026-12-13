import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/theme/app_colors.dart';
import 'package:dr_jabel/features/product_details/data/datasources/product_details_remote_data_source.dart';
import 'package:dr_jabel/features/product_details/data/models/product_details_model.dart';
import 'package:dr_jabel/features/product_details/domain/entities/product_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_account.dart';
import 'fakes/mock_home_remote_data_source.dart';
import 'fakes/mock_product_details_payloads.dart';
import 'helpers/test_app.dart';

/// The whole app with what Mobile settings saves: the home screen, the
/// product screen and the About screen follow it.

const _session = <String, Object>{
  StorageKeys.onboardingSeen: true,
  ...signedInPrefs,
};

const _vitaminC = 104;

/// The demo home with two lines in the news bar module.
class _WithLines extends MockHomeRemoteDataSource {
  const _WithLines() : super(latency: Duration.zero);

  @override
  Future<List<String>> fetchNewsLines(String languageCode) async => const [
    'توصيل مجاني هذا الأسبوع',
    'أهلًا بكم',
  ];
}

/// The demo product with everything a real one can carry.
class _RichProducts implements ProductDetailsRemoteDataSource {
  const _RichProducts([this.extra = const {}]);

  final Map<String, Object?> extra;

  @override
  Future<ProductDetails> fetchProduct(int id, String languageCode) async =>
      ProductDetailsModel.fromJson({
        ...mockProductPayload(id, languageCode),
        'brand': {'id': 1, 'name': 'Now Foods', 'logo_url': ''},
        'rating': 4.5,
        'reviews_count': 12,
        'offer': {'name': 'عرض الصيف'},
        'price': 10,
        'final_price': 6.5,
        'key_features': 'يدعم المناعة\nخالٍ من السكر',
        'tips': 'أذب قرصًا في كوب ماء\nتناوله بعد الأكل',
        'shipping_info': 'التوصيل خلال يومين',
        'attributes': {
          'النكهة': [
            {'id': 1, 'name': 'برتقال'},
          ],
        },
        ...extra,
      }, languageCode);
}

Finder _key(String key) => find.byKey(ValueKey(key));

Finder get _homeList => find
    .descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    )
    .first;

Future<void> _bring(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 250, scrollable: _homeList);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openProduct(
  WidgetTester tester, {
  Map<String, Object?> settings = const {},
  ProductDetailsRemoteDataSource products = const _RichProducts(),
  Size size = const Size(1179, 2556),
}) async {
  await pumpApp(
    tester,
    _session,
    size: size,
    mobileSettings: settings,
    productRemote: products,
  );
  final card = _key('product-$_vitaminC');
  await _bring(tester, card);
  await tester.tap(card);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => AppColors.primary = AppColors.brand);

  group('home screen', () {
    testWidgets('the titles and lists of the dashboard show', (tester) async {
      await pumpApp(
        tester,
        _session,
        mobileSettings: const {
          'mobile_home_section_category_title_ar': 'تسوق حسب القسم',
          'mobile_home_product_sections': [
            {'source': 'new_arrivals', 'title_ar': 'وصل الآن', 'limit': 2},
          ],
        },
      );
      await _bring(tester, find.text('تسوق حسب القسم'));
      await _bring(tester, find.text('وصل الآن'));
      expect(find.text('وصل الآن'), findsOneWidget);
    });

    testWidgets('the news bar shows the module\'s lines', (tester) async {
      await pumpApp(tester, _session, homeRemote: const _WithLines());
      expect(_key('home-news-lines'), findsOneWidget);
      expect(_key('home-news-bar'), findsNothing, reason: 'no blog posts');
      expect(find.text('توصيل مجاني هذا الأسبوع'), findsWidgets);
    });

    testWidgets('without lines or saved lists it keeps the blog news and one '
        'row per category', (tester) async {
      await pumpApp(tester, _session);
      expect(_key('home-news-bar'), findsOneWidget);
      expect(_key('home-news-lines'), findsNothing);
      expect(_key('home-categories-title'), findsNothing);
      expect(AppColors.primary, AppColors.brand);
    });

    testWidgets('the app colour is the dashboard\'s', (tester) async {
      await _openProduct(
        tester,
        settings: const {'mobile_primary_color': '#1D4ED8'},
      );
      const blue = Color(0xFF1D4ED8);
      expect(AppColors.primary, blue);
      final price = tester.widget<Text>(find.text('6.50 د.أ').first);
      expect(price.style?.color, blue);
    });
  });

  group('product screen', () {
    testWidgets('keeps the status bar readable once scrolled', (tester) async {
      await _openProduct(tester, size: const Size(960, 1704));
      expect(_key('product-status-backdrop'), findsNothing);
      tester.view.padding = const FakeViewPadding(top: 141);
      await tester.pumpAndSettle();
      await tester.drag(_key('product-category'), const Offset(0, -700));
      await tester.pumpAndSettle();
      expect(_key('product-status-backdrop'), findsOneWidget);
    });

    testWidgets('shows the brand, rating, discount and offer', (tester) async {
      await _openProduct(tester);
      expect(
        find.descendant(
          of: _key('product-brand'),
          matching: find.text('Now Foods'),
        ),
        findsOneWidget,
      );
      expect(find.text('4.5'), findsOneWidget);
      expect(find.text('(12 تقييم)'), findsOneWidget);
      expect(find.text('خصم 35%'), findsOneWidget);
      expect(find.text('10.00 د.أ'), findsOneWidget, reason: 'the old price');
      expect(find.text('عرض الصيف'), findsOneWidget);
    });

    testWidgets('each tab shows its own part of the product', (tester) async {
      await _openProduct(tester);
      expect(_key('product-tab-content-overview'), findsOneWidget);
      expect(find.textContaining('يحتوي على فيتامين سي'), findsOneWidget);

      await _tap(tester, _key('product-tab-features'));
      expect(find.text('يدعم المناعة'), findsOneWidget);
      expect(find.text('خالٍ من السكر'), findsOneWidget);
      expect(find.textContaining('يحتوي على فيتامين سي'), findsNothing);

      await _tap(tester, _key('product-tab-specs'));
      expect(find.text('النكهة'), findsOneWidget);
      expect(find.text('برتقال'), findsOneWidget);

      await _tap(tester, _key('product-tab-installation'));
      expect(find.text('أذب قرصًا في كوب ماء'), findsOneWidget);
      expect(find.text('2.'), findsOneWidget);

      await _tap(tester, _key('product-tab-shipping'));
      expect(find.text('التوصيل خلال يومين'), findsOneWidget);
    });

    testWidgets('the tabs follow the dashboard\'s order and names', (
      tester,
    ) async {
      await _openProduct(
        tester,
        settings: const {
          'mobile_product_tabs': [
            {'source': 'shipping', 'title_ar': 'التوصيل'},
            {'source': 'features', 'title_ar': 'لماذا هذا المنتج'},
          ],
        },
      );
      expect(_key('product-tab-overview'), findsNothing);
      expect(_key('product-tab-content-shipping'), findsOneWidget);
      expect(find.text('التوصيل'), findsOneWidget);
      expect(find.text('لماذا هذا المنتج'), findsOneWidget);
      // Right to left: the first tab is on the right.
      expect(
        tester.getCenter(_key('product-tab-shipping')).dx,
        greaterThan(tester.getCenter(_key('product-tab-features')).dx),
      );
    });

    testWidgets('a product with only a description has no tab bar and none '
        'of the extras', (tester) async {
      await _openProduct(
        tester,
        products: const _RichProducts({
          'brand': null,
          'offer': null,
          'reviews_count': 0,
          'price': 6.5,
          'key_features': '',
          'tips': null,
          'shipping_info': '  ',
          'attributes': <String, Object>{},
        }),
      );
      expect(_key('product-tab-bar'), findsNothing);
      expect(_key('product-tab-content-overview'), findsOneWidget);
      for (final extra in ['brand', 'rating', 'discount', 'offer']) {
        expect(_key('product-$extra'), findsNothing, reason: extra);
      }
    });

    testWidgets('a small phone with long names does not overflow', (
      tester,
    ) async {
      await _openProduct(
        tester,
        size: const Size(960, 1704), // 320 × 568
        products: const _RichProducts({
          'brand': {'name': 'علامة تجارية باسم طويل جدًا لا ينتهي أبدًا'},
          'offer': {'name': 'عرض نهاية الموسم الكبير على كل المكملات'},
          'price': 123456.5,
          'final_price': 100000.25,
          'number': 2,
        }),
      );
      for (final tab in [
        'features',
        'specs',
        'installation',
        'shipping',
        'overview',
      ]) {
        await tester.ensureVisible(_key('product-tab-$tab'));
        await _tap(tester, _key('product-tab-$tab'));
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('About the app', () {
    Future<void> openAbout(
      WidgetTester tester,
      Map<String, Object?> settings,
    ) async {
      await pumpApp(tester, _session, mobileSettings: settings);
      await tester.tap(find.text('حسابي').last);
      await tester.pumpAndSettle();
      await _tap(tester, _key('menu-about'));
    }

    testWidgets('shows what the dashboard wrote', (tester) async {
      await openAbout(tester, const {
        'site_name_ar': 'صيدليتي',
        'mobile_site_name_ar': 'اسم قديم',
        'site_description_ar': 'وصف المتجر',
        'about_title_ar': 'قصتنا',
        'about_content_ar': 'بدأنا في عمان',
        'address_ar': 'عمان، شارع المدينة',
        'working_hours_ar': 'يوميًا 9 - 11',
        'friday_hours_ar': '2 - 11',
      });
      for (final text in [
        'صيدليتي',
        'وصف المتجر',
        'قصتنا',
        'بدأنا في عمان',
        'عمان، شارع المدينة',
        'يوميًا 9 - 11',
        'الجمعة: 2 - 11',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.text('اسم قديم'), findsNothing);
    });

    testWidgets('a Friday text that names the day is not named twice', (
      tester,
    ) async {
      await openAbout(tester, const {'friday_hours_ar': 'الجمعة: 4 - 10'});
      expect(find.text('الجمعة: 4 - 10'), findsOneWidget);
    });

    testWidgets('keeps the app\'s own text with nothing saved', (tester) async {
      await openAbout(tester, const {});
      expect(find.text('دكتور جبل'), findsOneWidget);
      expect(_key('about-section-0'), findsNothing);
      expect(_key('about-logo'), findsNothing);
    });
  });

  testWidgets('the policies list has the returns page and the FAQ', (
    tester,
  ) async {
    await pumpApp(tester, _session);
    await tester.tap(find.text('حسابي').last);
    await tester.pumpAndSettle();
    await _tap(tester, _key('menu-policies'));
    expect(find.text('سياسة الإرجاع والاستبدال'), findsOneWidget);
    expect(find.text('الأسئلة الشائعة'), findsOneWidget);
  });
}
