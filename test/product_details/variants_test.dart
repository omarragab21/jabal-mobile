import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/sharing/share_link.dart';
import 'package:dr_jabel/core/platform/clipboard_writer.dart';
import 'package:dr_jabel/features/cart/data/datasources/api_cart_catalogue.dart';
import 'package:dr_jabel/features/cart/domain/usecases/add_to_cart.dart';
import 'package:dr_jabel/features/cart/domain/usecases/cart_use_cases.dart';
import 'package:dr_jabel/features/cart/domain/usecases/update_cart_item.dart';
import 'package:dr_jabel/features/cart/domain/usecases/watch_cart_count.dart';
import 'package:dr_jabel/features/product_details/data/datasources/product_details_remote_data_source.dart';
import 'package:dr_jabel/features/product_details/data/models/product_details_model.dart';
import 'package:dr_jabel/features/product_details/data/repositories/product_details_repository_impl.dart';
import 'package:dr_jabel/features/product_details/domain/entities/product_details.dart';
import 'package:dr_jabel/features/product_details/domain/usecases/get_product_details.dart';
import 'package:dr_jabel/features/product_details/presentation/cubit/product_details_cubit.dart';
import 'package:dr_jabel/features/product_details/presentation/product_details_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_api_client.dart';
import '../fakes/mock_cart_repository.dart';
import '../helpers/test_app.dart';

// The shapes `GET /v1/mobile/products/{id}` answers with.

Map<String, Object?> _value(int id, String name, [String? code]) => {
  'id': id,
  'name': name,
  'value_code': code,
};

Map<String, Object?> _variant(
  int id,
  num price,
  int stock,
  String size, {
  required int sizeId,
  bool black = false,
  bool main = false,
}) => {
  'id': id,
  'price': price,
  'final_price': price,
  'number': stock,
  'is_main': main,
  'is_active': true,
  'attributes': {
    'الحجم': [_value(sizeId, size, 'code_$sizeId')],
    if (black) 'اللون': [_value(29, 'اسود', '#231515')],
  },
  'images': [
    {'image_url': 'https://example.com/$id.jpg'},
  ],
};

Map<String, Object?> _product(int id, List<Map<String, Object?>> variants) {
  final own = variants.firstWhere((v) => v['id'] == id);
  return {
    ...own,
    'name': 'سيروم مرطب',
    'product_description': 'وصف',
    'category': {'id': 3, 'name': 'العناية'},
    'variants': variants,
  };
}

/// Pack sizes only, listed out of order, the biggest one sold out.
List<Map<String, Object?>> _sizes(int main) => [
  _variant(900, 145, 0, '60 كبسولة', sizeId: 11),
  _variant(main, 45, 29, '20 قرص', sizeId: 4, main: true),
  _variant(901, 85, 3, '40 قرص', sizeId: 5),
];

/// The staging serum: the basic version has no colour, the others do.
final _serum = [
  _variant(276, 20, 10, '500 مل', sizeId: 16, black: true),
  _variant(273, 5, 10, '30 مل', sizeId: 13, black: true),
  _variant(269, 20, 124, '30 مل', sizeId: 13, main: true),
  _variant(274, 10, 6, '50 مل', sizeId: 14, black: true),
];

ProductDetails _parse(int id, List<Map<String, Object?>> variants) =>
    ProductDetailsModel.fromJson(_product(id, variants), 'ar');

class _Remote implements ProductDetailsRemoteDataSource {
  const _Remote(this.build);
  final List<Map<String, Object?>> Function(int id) build;

  @override
  Future<ProductDetails> fetchProduct(int id, String languageCode) async =>
      _parse(id, build(id));
}

class _NoClipboard implements ClipboardWriter {
  @override
  Future<void> copy(String text) async {}
}

ProductDetailsCubit _cubit(MockCartRepository cart, ProductDetailsArgs args) =>
    ProductDetailsCubit(
      args: args,
      getProductDetails: GetProductDetails(
        ProductDetailsRepositoryImpl(_Remote((_) => _sizes(281))),
      ),
      addToCart: AddToCart(cart),
      updateCartItem: UpdateCartItem(cart),
      replaceCartItem: ReplaceCartItem(cart),
      watchCartCount: WatchCartCount(cart),
      shareLink: ShareLink(RecordingLinkOpener(), _NoClipboard()),
    );

Map<int, int> _rows(List<dynamic> lines) => {
  for (final line in lines) line.productId as int: line.quantity as int,
};

void main() {
  group('option groups', () {
    test('one group, cheapest first, current one selected', () {
      final group = _parse(281, _sizes(281)).variantChoices.single;
      expect(group.name, 'الحجم');
      expect(group.isColor, isFalse, reason: 'a code is not a colour');
      expect([for (final c in group.choices) c.target.id], [281, 901, 900]);
      expect(group.selected.target.id, 281);
      expect(group.choices.last.target.inStock, isFalse);
    });

    test('a product with a single version has nothing to choose', () {
      expect(_parse(281, [_sizes(281)[1]]).variantChoices, isEmpty);
    });

    test('the version without a colour stays reachable', () {
      var product = _parse(269, _serum);
      var groups = product.variantChoices;
      expect([for (final g in groups) g.name], ['الحجم', 'اللون']);
      expect(groups[1].choices.first.value, isNull);
      expect(groups[1].choices.first.selected, isTrue);

      // 500 ml only exists in black: picking it changes the colour too.
      final big = groups[0].choices.last;
      expect(big.target.id, 276);
      product = product.withVariant(big.target);
      expect(product.finalPrice, 20);
      expect(product.images, ['https://example.com/276.jpg']);

      // Back to 30 ml keeps the black one, then "standard" is the basic.
      groups = product.variantChoices;
      expect(groups[0].choices.first.target.id, 273);
      product = product.withVariant(groups[0].choices.first.target);
      expect(product.variantChoices[1].choices.first.target.id, 269);
    });
  });

  group('gallery', () {
    test('holds every version\'s pictures once, in version order', () {
      final product = _parse(269, _serum);
      final urls = [for (final g in product.gallery) g.url];
      expect(urls.toSet(), hasLength(urls.length));
      expect(urls.length, product.variants.length);
      for (final g in product.gallery) {
        expect(g.url, 'https://example.com/${g.variantId}.jpg');
      }
    });

    test('choosing a version jumps to its picture, swiping picks it', () async {
      final cubit = _cubit(
        MockCartRepository(),
        const ProductDetailsArgs(productId: 281),
      );
      await cubit.load('ar');
      final product = cubit.state.product!;
      expect(product.gallery[cubit.state.imageIndex].variantId, 281);

      final twin = product.variants.firstWhere((v) => v.id == 901);
      cubit.selectVariant(twin);
      expect(cubit.state.imageIndex, product.galleryIndexOf(901));

      // Swiping to another version's picture selects that version.
      final at = product.galleryIndexOf(281);
      cubit.selectImage(at);
      expect(cubit.state.product!.id, 281);
      expect(cubit.state.imageIndex, at);
      await cubit.close();
    });
  });

  group('cubit', () {
    test('choosing a version changes price and caps the quantity', () async {
      final cart = MockCartRepository();
      final cubit = _cubit(cart, const ProductDetailsArgs(productId: 281));
      await cubit.load('ar');
      for (var i = 0; i < 9; i++) {
        cubit.increment();
      }
      final twin = cubit.state.product!.variants.firstWhere((v) => v.id == 901);
      cubit.selectVariant(twin);
      expect(cubit.state.quantity, 3);
      expect(cubit.state.total, 255);
      expect(await cubit.submit(), isTrue);
      expect(_rows(await cart.getLines()), {901: 3});
      await cubit.close();
    });

    test('a sold-out version cannot be added', () async {
      final cart = MockCartRepository();
      final cubit = _cubit(cart, const ProductDetailsArgs(productId: 281));
      await cubit.load('ar');
      cubit.selectVariant(cubit.state.product!.variants.first);
      expect(cubit.state.product!.inStock, isFalse);
      expect(await cubit.submit(), isFalse);
      expect(await cart.getLines(), isEmpty);
      await cubit.close();
    });

    test('editing a cart row to another version replaces it', () async {
      final cart = MockCartRepository(initial: {281: 2, 901: 2});
      final cubit = _cubit(
        cart,
        const ProductDetailsArgs(productId: 281, cartQuantity: 2),
      );
      await cubit.load('ar');
      cubit.selectVariant(
        cubit.state.product!.variants.firstWhere((v) => v.id == 901),
      );
      expect(await cubit.submit(), isTrue);
      // 2 + 2, but only 3 are in stock.
      expect(_rows(await cart.getLines()), {901: 3});
      await cubit.close();
    });

    test('reading again keeps the chosen version', () async {
      final cubit = _cubit(
        MockCartRepository(),
        const ProductDetailsArgs(productId: 281),
      );
      await cubit.load('ar');
      cubit.selectVariant(
        cubit.state.product!.variants.firstWhere((v) => v.id == 901),
      );
      await cubit.load('en');
      expect(cubit.state.product!.id, 901);
      await cubit.close();
    });
  });

  test('a cart row names every option of its version', () async {
    final api = FakeApiClient((_) => {'data': _product(276, _serum)});
    final result = await ApiCartCatalogue(api).productsByIds([276], 'ar');
    final row = result.when(
      success: (p) => p.single,
      failure: (f) => fail('$f'),
    );
    expect(row.sizeLabel, '500 مل · اسود');
  });

  testWidgets('the page lets the customer pick a version', (tester) async {
    await pumpApp(tester, const {
      StorageKeys.onboardingSeen: true,
      ...signedInPrefs,
    }, productRemote: _Remote(_sizes));
    final card = find.byKey(const ValueKey('product-104'));
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find
          .descendant(
            of: find.byType(RefreshIndicator),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();

    final twin = find.byKey(const ValueKey('variant-الحجم-5'));
    await tester.ensureVisible(twin);
    await tester.pumpAndSettle();
    expect(find.textContaining('الحجم: '), findsOneWidget);
    expect(find.text('غير متوفر'), findsOneWidget, reason: 'the sold-out size');
    await tester.tap(twin);
    await tester.pumpAndSettle();
    expect(find.text('باقي 3 فقط'), findsOneWidget);
    // Under the name, in the option row and on the button.
    expect(find.text('85.00 د.أ'), findsNWidgets(3));

    await tester.tap(find.byKey(const ValueKey('variant-الحجم-11')));
    await tester.pumpAndSettle();
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
  });
}
