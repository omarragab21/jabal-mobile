import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/error/failures.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/utils/result.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/features/address/presentation/widgets/hint_tooltip.dart';
import 'package:dr_jabel/features/home/data/models/brand_model.dart';
import 'package:dr_jabel/features/home/data/models/product_model.dart';
import 'package:dr_jabel/features/home/data/repositories/home_repository_impl.dart';
import 'package:dr_jabel/features/home/presentation/pages/brands_page.dart';
import 'package:dr_jabel/features/home/presentation/pages/category_page.dart';
import 'package:dr_jabel/features/home/presentation/widgets/brand_tile.dart';
import 'package:dr_jabel/features/home/presentation/widgets/brands_row.dart';
import 'package:dr_jabel/features/home/presentation/widgets/category_chips.dart';
import 'package:dr_jabel/features/main/presentation/widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account.dart';
import '../fakes/mock_home_payloads.dart';
import '../fakes/mock_home_remote_data_source.dart';
import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};
const _english = {..._session, StorageKeys.languageCode: 'en'};

/// Brands fail until [healthy] is switched on.
class _FlakyBrands extends MockHomeRemoteDataSource {
  _FlakyBrands() : super(latency: Duration.zero);
  bool healthy = false;

  @override
  Future<List<BrandModel>> fetchBrands(String languageCode) => healthy
      ? super.fetchBrands(languageCode)
      : Future.error(const NetworkException());
}

class _NoBrands extends MockHomeRemoteDataSource {
  const _NoBrands() : super(latency: Duration.zero);

  @override
  Future<List<BrandModel>> fetchBrands(String languageCode) async => const [];
}

class _NoProducts extends MockHomeRemoteDataSource {
  const _NoProducts() : super(latency: Duration.zero);

  @override
  Future<List<ProductModel>> fetchProducts(
    String languageCode, {
    String? search,
  }) async => const [];
}

Finder _brand(int id) => find.byKey(ValueKey('brand-$id'));
Finder _product(int id) => find.byKey(ValueKey('product-$id'));
Finder _title(String text) =>
    find.descendant(of: find.byType(AppPageHeader), matching: find.text(text));

/// The header's own back arrow (the first button of the header).
Future<void> _back(WidgetTester tester) async {
  await tester.tap(
    find
        .descendant(
          of: find.byType(AppPageHeader),
          matching: find.byType(InkResponse),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> _dismissHint(WidgetTester tester) async {
  if (find.byType(HintTooltip).evaluate().isNotEmpty) {
    await tester.tap(find.byType(HintTooltip));
    await tester.pumpAndSettle();
  }
}

Future<void> _scrollHomeTo(WidgetTester tester, Finder finder) async {
  await _dismissHint(tester);
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// The arrow of the home brands row.
Finder _seeAll(String label) => find.descendant(
  of: find.byType(BrandsRow),
  matching: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  ),
);

Future<void> _openBrandsPage(WidgetTester tester, String seeAll) async {
  await _scrollHomeTo(tester, find.byType(BrandsRow));
  await tester.tap(_seeAll(seeAll));
  await tester.pumpAndSettle();
}

void main() {
  group('BrandModel', () {
    test('reads translations in the requested language', () {
      final ar = BrandModel.fromJson(mockBrands[1], 'ar');
      final en = BrandModel.fromJson(mockBrands[1], 'en');
      expect(ar.name, 'سيتافيل');
      expect(en.name, 'Cetaphil');
      expect(ar.id, 1);
      expect(ar.isFeatured, isTrue);
      expect(ar.logoUrl, endsWith('/brands/cetaphil.png'));
    });

    test('also reads name_ar / name_en and a plain name', () {
      expect(
        BrandModel.fromJson({
          'id': 4,
          'name_ar': 'أ',
          'name_en': 'A',
        }, 'en').name,
        'A',
      );
      expect(BrandModel.fromJson({'id': 4, 'name_ar': 'أ'}, 'en').name, 'أ');
      expect(
        BrandModel.fromJson({'id': 4, 'name': 'Plain'}, 'ar').name,
        'Plain',
      );
    });

    test('a missing logo is null, not a broken url', () {
      expect(BrandModel.fromJson({'id': 4, 'name': 'X'}, 'ar').logoUrl, isNull);
    });

    test('visibleList drops inactive / nameless / id-less, keeps order', () {
      final list = BrandModel.visibleList([
        {'id': 5, 'name': 'e', 'sort_order': 2},
        {'id': 6, 'name': 'off', 'is_active': false},
        {'id': 7, 'name': '', 'sort_order': 0},
        {'name': 'no id'},
        {'id': 8, 'name': 'f', 'sort_order': 1},
        {'id': 9, 'name': 'g', 'sort_order': 1},
        'garbage',
      ], 'ar');
      expect(list.map((b) => b.id), [8, 9, 5]);
      expect(BrandModel.visibleList(null, 'ar'), isEmpty);
    });
  });

  group('Product brand', () {
    Map<String, dynamic> product(Map<String, dynamic> extra) => {
      'id': 1,
      'price': 5,
      'name': 'p',
      ...extra,
    };

    test('brand_id, nested brand.id, or none', () {
      expect(ProductModel.fromJson(product({'brand_id': 3}), 'ar').brandId, 3);
      expect(
        ProductModel.fromJson(
          product({
            'brand': {'id': 4},
          }),
          'ar',
        ).brandId,
        4,
      );
      expect(
        ProductModel.fromJson(product({'brand_id': '5'}), 'ar').brandId,
        5,
      );
      expect(
        ProductModel.fromJson(product({'brand': null}), 'ar').brandId,
        isNull,
      );
      expect(ProductModel.fromJson(product({}), 'ar').brandId, isNull);
      expect(
        ProductModel.fromJson(product({'brand_id': 0}), 'ar').brandId,
        isNull,
      );
    });
  });

  group('HomeRepository brands', () {
    const fast = MockHomeRemoteDataSource(latency: Duration.zero);

    test('getBrands: visible ones in display order', () async {
      final result = await HomeRepositoryImpl(fast).getBrands('ar');
      final brands = (result as Success).data as List;
      expect(brands.map((b) => b.id), [1, 2, 3]);
    });

    test('getBrandPage: only that brand\'s products', () async {
      final result = await HomeRepositoryImpl(fast).getBrandPage(1, 'en');
      final page = (result as Success).data;
      expect(page.category.name, 'Cetaphil');
      expect(page.products.map((p) => p.id), [104, 105, 106]);
      expect(page.category.hasSubCategories, isFalse);
    });

    test('getBrandPage: unknown / hidden brand is not found', () async {
      for (final id in [999, 9]) {
        final result = await HomeRepositoryImpl(fast).getBrandPage(id, 'ar');
        expect((result as Err).failure, isA<NotFoundFailure>(), reason: '$id');
      }
    });

    test('getHome carries the brands and survives them failing', () async {
      final ok = await HomeRepositoryImpl(fast).getHome('ar');
      expect((ok as Success).data.brands.map((b) => b.id), [1, 2, 3]);
      final down = await HomeRepositoryImpl(_FlakyBrands()).getHome('ar');
      expect(down, isA<Success<dynamic>>());
      expect((down as Success).data.brands, isEmpty);
      expect((down as Success).data.sections, isNotEmpty);
    });
  });

  group('home brands row', () {
    testWidgets('AR: after the second product row, in display order', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await _scrollHomeTo(tester, find.byType(BrandsRow));
      expect(find.text('العلامات التجارية'), findsOneWidget);
      expect(_brand(1), findsOneWidget);
      expect(_brand(2), findsOneWidget);
      expect(_brand(9), findsNothing); // inactive
      // RTL: first brand is the rightmost
      expect(
        tester.getCenter(_brand(1)).dx,
        greaterThan(tester.getCenter(_brand(2)).dx),
      );
      expect(find.text('سيتافيل'), findsWidgets);
    });

    testWidgets('tapping a logo opens that brand\'s products', (tester) async {
      await pumpApp(tester, _session);
      await _scrollHomeTo(tester, _brand(1));
      await tester.tap(_brand(1));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryPage), findsOneWidget);
      expect(_title('سيتافيل'), findsOneWidget);
      for (final id in [104, 105, 106]) {
        expect(_product(id), findsOneWidget, reason: '$id');
      }
      expect(_product(119), findsNothing);
      expect(_product(202), findsNothing);
      expect(find.byType(CategoryChips), findsNothing);
      expect(find.byType(AppBottomNavBar), findsNothing);
    });

    testWidgets('no brands: no row at all', (tester) async {
      await pumpApp(tester, _session, homeRemote: const _NoBrands());
      await _dismissHint(tester);
      await tester.drag(find.byType(RefreshIndicator), const Offset(0, -6000));
      await tester.pumpAndSettle();
      expect(find.byType(BrandsRow), findsNothing);
      expect(find.text('العلامات التجارية'), findsNothing);
    });

    testWidgets('brands failing does not break the home page', (tester) async {
      await pumpApp(tester, _session, homeRemote: _FlakyBrands());
      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byType(BrandsRow), findsNothing);
    });
  });

  group('brands page', () {
    testWidgets('AR: header, cart, three-across grid', (tester) async {
      await pumpApp(tester, _session);
      await _openBrandsPage(tester, 'عرض الكل');
      expect(find.byType(BrandsPage), findsOneWidget);
      expect(find.byType(AppBottomNavBar), findsNothing);
      expect(_title('العلامات التجارية'), findsOneWidget);
      expect(find.byType(BrandTile), findsNWidgets(3));
      expect(_brand(9), findsNothing);
      final a = tester.getCenter(_brand(1));
      final b = tester.getCenter(_brand(2));
      final c = tester.getCenter(_brand(3));
      expect(a.dy, b.dy); // same row
      expect(b.dy, c.dy);
      expect(a.dx, greaterThan(b.dx)); // RTL order
      expect(b.dx, greaterThan(c.dx));
    });

    testWidgets('a brand opens its products, back returns to the grid', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await _openBrandsPage(tester, 'عرض الكل');
      await tester.tap(_brand(2));
      await tester.pumpAndSettle();
      expect(_title('فيشي'), findsOneWidget);
      for (final id in [119, 120, 201]) {
        expect(_product(id), findsOneWidget, reason: '$id');
      }
      expect(_product(104), findsNothing);
      await _back(tester);
      expect(find.byType(BrandsPage), findsOneWidget);
    });

    testWidgets('EN: English title and names', (tester) async {
      await pumpApp(tester, _english);
      await _openBrandsPage(tester, 'See all');
      expect(_title('Brands'), findsOneWidget);
      expect(find.text('Cetaphil'), findsOneWidget);
      expect(find.text('Vichy'), findsOneWidget);
      expect(find.text('CeraVe'), findsOneWidget);
      await tester.tap(_brand(3));
      await tester.pumpAndSettle();
      expect(_title('CeraVe'), findsOneWidget);
      expect(_product(202), findsOneWidget);
    });

    testWidgets('a brand without products says so', (tester) async {
      await pumpApp(tester, _session, homeRemote: const _NoProducts());
      // no products => no sections: the row is at the end of the home page
      await _scrollHomeTo(tester, find.byType(BrandsRow));
      await tester.tap(_brand(1));
      await tester.pumpAndSettle();
      expect(_title('سيتافيل'), findsOneWidget);
      expect(find.text('لا توجد منتجات لهذه العلامة التجارية'), findsOneWidget);
    });

    testWidgets('load failure shows retry, retry recovers', (tester) async {
      final remote = _FlakyBrands()..healthy = true;
      await pumpApp(tester, _session, homeRemote: remote);
      await _openBrandsPage(tester, 'عرض الكل');
      remote.healthy = false;
      // reload the page through a fresh visit
      await _back(tester);
      await _scrollHomeTo(tester, find.byType(BrandsRow));
      await tester.tap(_seeAll('عرض الكل'));
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تحميل العلامات التجارية'), findsOneWidget);
      remote.healthy = true;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byType(BrandTile), findsNWidgets(3));
    });
  });
}
