import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/error/failures.dart';
import 'package:dr_jabel/features/address/domain/entities/delivery_location.dart';
import 'package:dr_jabel/features/address/domain/entities/geo_point.dart';
import 'package:dr_jabel/features/cart/domain/entities/cart.dart';
import 'package:dr_jabel/features/cart/domain/usecases/cart_use_cases.dart';
import 'package:dr_jabel/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';
import 'package:dr_jabel/features/checkout/domain/services/pricing_calculator.dart';
import 'package:dr_jabel/features/checkout/domain/usecases/checkout_use_cases.dart';
import 'package:dr_jabel/features/checkout/presentation/cubit/checkout_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_checkout.dart';
import '../fakes/mock_cart_catalogue.dart';
import '../fakes/mock_cart_repository.dart';

const _vitaminC = 104; // 6.50

const _home = DeliveryLocation(
  point: GeoPoint(31.95, 35.91),
  label: 'البيت',
  details: '32, سهيل بن عمرو',
  addressId: 'a1',
);

class _Setup {
  _Setup({DeliveryLocation? address = _home})
    : cart = MockCartRepository(initial: const {_vitaminC: 2}) {
    final repository = CheckoutRepositoryImpl(remote);
    cubit = CheckoutCubit(
      getCurrentCart: GetCurrentCart(
        GetCartLines(cart),
        const GetCart(MockCartCatalogue(latency: Duration.zero)),
      ),
      getOptions: GetCheckoutOptions(repository),
      applyPromoCode: ApplyPromoCode(repository),
      placeOrder: PlaceOrder(repository),
      quoteOffers: QuoteOffers(repository),
      clearCart: ClearCart(cart),
      findAddress: (_) => null,
      address: address,
    );
  }

  final FakeCheckoutRemote remote = FakeCheckoutRemote();
  final MockCartRepository cart;
  late final CheckoutCubit cubit;
}

void main() {
  test('a buy-and-get offer comes off the checkout total', () async {
    final setup = _Setup();
    // Two of the same product, one of them free.
    await setup.cubit.load('ar');
    final subtotal = setup.cubit.state.pricing.subtotal;
    setup.remote.offers = OfferQuote(
      grossSubtotal: subtotal,
      offerDiscount: subtotal / 2,
    );
    await setup.cubit.load('ar');

    final pricing = setup.cubit.state.pricing;
    expect(pricing.offerSaving, closeTo(subtotal / 2, 0.01));
    expect(
      pricing.total,
      closeTo(subtotal / 2 + pricing.tax + pricing.deliveryFee, 0.01),
    );
    expect(setup.remote.quoted.last.single.quantity, 2);
    await setup.cubit.close();
  });

  group('PricingCalculator', () {
    const cart = Cart([
      CartItem(
        product: CartProduct(id: 1, name: 'C', price: 6.5, finalPrice: 6.5),
        quantity: 2,
      ),
      CartItem(
        product: CartProduct(id: 2, name: 'D', price: 9.75, finalPrice: 8.25),
        quantity: 1,
      ),
    ]); // 13.00 + 8.25 = 21.25

    test('adds delivery, and tax on the products after the code', () {
      final p = PricingCalculator.calculate(
        cart: cart,
        options: const CheckoutOptions(deliveryFee: 2, taxRate: 10),
        promo: const PromoDiscount(code: 'x', amount: 1.25),
      );
      expect(p.tax, closeTo(2, 1e-9));
      expect(p.taxRate, 10); // the label of the VAT row
      expect(p.total, closeTo(24, 1e-9));
    });

    test('free delivery from the threshold up', () {
      double fee(double threshold) => PricingCalculator.calculate(
        cart: cart,
        options: CheckoutOptions(
          deliveryFee: 2,
          freeDeliveryThreshold: threshold,
        ),
      ).deliveryFee;
      expect(fee(0), 2);
      expect(fee(21.25), 0);
      expect(fee(22), 2);
    });

    test('free delivery is judged on the products after the code', () {
      double fee(double code) => PricingCalculator.calculate(
        cart: cart,
        options: const CheckoutOptions(
          deliveryFee: 2,
          freeDeliveryThreshold: 20,
        ),
        promo: PromoDiscount(code: 'x', amount: code),
      ).deliveryFee;
      expect(fee(1.25), 0); // 21.25 - 1.25 = 20.00
      expect(fee(1.26), 2);
    });

    test('a code never takes off more than the products; empty is free', () {
      final p = PricingCalculator.calculate(
        cart: cart,
        options: const CheckoutOptions(deliveryFee: 2),
        promo: const PromoDiscount(code: 'x', amount: 100),
      );
      expect(p.total, 2);
      expect(
        PricingCalculator.calculate(
          cart: const Cart.empty(),
          options: const CheckoutOptions(deliveryFee: 2),
        ).total,
        0,
      );
    });
  });

  group('CheckoutCubit', () {
    test('the code: applied, refused, or not checkable', () async {
      final s = _Setup();
      await s.cubit.load('ar');
      s.cubit.promoChanged('nope');
      await s.cubit.applyPromo();
      expect(s.cubit.state.promoStatus, PromoStatus.invalid);
      s.cubit.promoChanged('Jabal2026');
      await s.cubit.applyPromo();
      expect(s.cubit.state.pricing.total, closeTo(13.7, 1e-9));
      s.remote.promoFailure = const NetworkException();
      s.cubit.promoChanged('Other');
      await s.cubit.applyPromo();
      expect(s.cubit.state.promoStatus, PromoStatus.failed);
      expect(s.cubit.state.failure, isA<NetworkFailure>());
      expect(s.cubit.state.promo, isNull);
      await s.cubit.close();
    });

    test(
      'an applied code is priced with the cart, and dropped when refused',
      () async {
        final s = _Setup();
        await s.cubit.load('ar');
        s.cubit.promoChanged('Jabal2026');
        await s.cubit.applyPromo();
        await s.cubit.load('ar');
        expect(s.remote.quotedCodes.last, 'Jabal2026');
        expect(s.cubit.state.promo?.code, 'Jabal2026');

        s.remote.quoteRefusal =
            'This coupon code cannot be combined with active offers.';
        await s.cubit.load('ar');
        expect(s.cubit.state.promo, isNull);
        expect(s.cubit.state.promoStatus, PromoStatus.invalid);
        expect(s.cubit.state.failure?.message, s.remote.quoteRefusal);
        expect(s.remote.quotedCodes.last, isNull);
        await s.cubit.close();
      },
    );

    test('nothing is confirmed without an address', () async {
      final s = _Setup(address: null);
      await s.cubit.load('ar');
      expect(s.cubit.state.canConfirm, isFalse);
      await s.cubit.confirm();
      expect(s.remote.placed, isEmpty);
      await s.cubit.close();
    });

    test('a refused order keeps the cart; retrying places it once', () async {
      final s = _Setup();
      await s.cubit.load('ar');
      s.remote.orderFailure = const ServerException(
        'Out of stock',
        statusCode: 422,
      );
      await s.cubit.confirm();
      expect(s.cubit.state.phase, OrderPhase.failed);
      expect(s.cubit.state.failure?.message, 'Out of stock');
      expect(await s.cart.getLines(), isNotEmpty);

      s.cubit.acknowledgeFailure();
      s.remote.orderFailure = null;
      await Future.wait([s.cubit.confirm(), s.cubit.confirm()]);
      expect(s.cubit.state.phase, OrderPhase.placed);
      expect(s.remote.placed, hasLength(1));
      expect(s.remote.placed.single.shippingCost, 2);
      expect(s.remote.placed.single.shippingAddress, contains('البيت'));
      expect(await s.cart.getLines(), isEmpty);
      await s.cubit.close();
    });
  });
}
