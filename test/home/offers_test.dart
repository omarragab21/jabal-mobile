import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';
import 'package:dr_jabel/features/home/data/models/news_item_model.dart';
import 'package:dr_jabel/features/home/data/models/offer_model.dart';
import 'package:dr_jabel/features/home/data/repositories/home_repository_impl.dart';
import 'package:dr_jabel/features/home/presentation/pages/news_pages.dart';
import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/mock_home_remote_data_source.dart';

const _offer = {
  'id': 3,
  'offer_type': 'combined',
  'name': 'عرض الشتاء',
  'description': 'خصم على الفيتامينات',
  'discount': {'id': 1, 'calculation_type': 'percentage', 'value': 20},
  'buy_get_rule': {'id': 2, 'buy_quantity': 2, 'get_quantity': 1},
  'end_date': '2026-12-31T23:59:59.000000Z',
  'is_valid_now': true,
  'items': [
    {
      'product_id': 900001,
      'product': {
        'id': 900001,
        'name': 'منتج العرض',
        'price': 10,
        'final_price': 8,
        'is_active': true,
      },
    },
    {'product_id': 900002, 'product': null},
  ],
};

class _WithOffers extends MockHomeRemoteDataSource {
  const _WithOffers() : super(latency: Duration.zero);

  @override
  Future<List<OfferModel>> fetchOffers(String languageCode) async =>
      OfferModel.runningList([
        _offer,
        {..._offer, 'id': 4, 'is_valid_now': false},
        {..._offer, 'id': 5, 'items': <Object>[]},
      ], languageCode);
}

class _OffersDown extends MockHomeRemoteDataSource {
  const _OffersDown() : super(latency: Duration.zero);

  @override
  Future<List<OfferModel>> fetchOffers(String languageCode) =>
      Future.error(const ServerException('down'));
}

void main() {
  _quoteTests();
  test('an offer reads its discount, rule, dates and products', () {
    final offer = OfferModel.fromJson(_offer, 'ar');
    expect(offer.name, 'عرض الشتاء');
    expect(offer.discountValue, 20);
    expect(offer.fixedDiscount, isFalse);
    expect((offer.buyQuantity, offer.getQuantity), (2, 1));
    expect(offer.endDate, '2026-12-31');
    expect(offer.productIds, [900001, 900002]);
    expect(offer.products.single.finalPrice, 8);
  });

  test('the offer type decides which parts count', () {
    final discount = OfferModel.fromJson({
      ..._offer,
      'offer_type': 'discount',
    }, 'ar');
    expect(discount.hasBuyGet, isFalse);
    final bundle = OfferModel.fromJson({
      ..._offer,
      'offer_type': 'bundle',
    }, 'ar');
    expect(bundle.hasDiscount, isFalse);
    expect(bundle.hasBuyGet, isTrue);
  });

  test('home keeps running offers that have products to show', () async {
    final result = await HomeRepositoryImpl(const _WithOffers()).getHome('ar');
    final offers = result.when(success: (d) => d.offers, failure: (_) => null);
    expect(offers!.map((o) => o.id), [3]);
    expect(offers.single.products.map((p) => p.id), [900001]);
  });

  test('a failing offers list does not fail the home page', () async {
    final result = await HomeRepositoryImpl(const _OffersDown()).getHome('ar');
    final data = result.when(success: (d) => d, failure: (_) => null);
    expect(data, isNotNull);
    expect(data!.offers, isEmpty);
  });

  test('article blocks become headings, paragraphs and list items', () {
    final html = NewsItemModel.blocksHtml([
      {
        'type': 'list',
        'sort_order': 2,
        'list_items': ['أول', 'ثان'],
      },
      {'type': 'heading', 'sort_order': 1, 'title': 'عنوان'},
      {'type': 'callout', 'sort_order': 3, 'content': 'تنويه'},
    ]);
    expect(NewsArticlePage.blocks(html), [
      (true, 'عنوان'),
      (false, '• أول'),
      (false, '• ثان'),
      (false, 'تنويه'),
    ]);
  });
}

void _quoteTests() {
  test('the offer saving is only what the shown prices do not carry', () {
    // Buy 1 get 1 on two items of 50: the server takes 50 off.
    const free = OfferQuote(grossSubtotal: 100, offerDiscount: 50);
    expect(free.savingOn(100), 50);
    // A 20% offer already in the price (80 shown) leaves nothing to take.
    const inPrice = OfferQuote(grossSubtotal: 100, offerDiscount: 20);
    expect(inPrice.savingOn(80), 0);
    expect(
      const OfferQuote(grossSubtotal: 0, offerDiscount: 0).savingOn(80),
      0,
    );
  });
}
