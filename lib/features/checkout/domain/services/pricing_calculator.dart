import '../../../cart/domain/entities/cart.dart';
import '../entities/checkout_entities.dart';

/// All the order's arithmetic in one place, so the page only shows numbers.
/// It follows the website and the server: free delivery and tax are both worked
/// out on the products after the code.
abstract final class PricingCalculator {
  static CheckoutPricing calculate({
    required Cart cart,
    required CheckoutOptions options,
    PromoDiscount? promo,
    OfferQuote? quote,
  }) {
    final subtotal = cart.subtotal;
    final saving = quote?.savingOn(subtotal) ?? 0;
    final products = subtotal - saving;
    // A code never takes off more than the products cost.
    final discount = (promo?.amount ?? 0).clamp(0, products).toDouble();
    final free =
        options.freeDeliveryThreshold > 0 &&
        _cents(products - discount) >= options.freeDeliveryThreshold;
    final delivery = cart.isEmpty || free ? 0.0 : options.deliveryFee;
    final tax = _cents((products - discount) * options.taxRate / 100);
    return CheckoutPricing(
      subtotal: subtotal,
      savings: cart.savings,
      promoDiscount: discount,
      offerSaving: saving,
      deliveryFee: delivery,
      tax: tax,
      taxRate: options.taxRate,
      total: _cents(products - discount + tax + delivery),
    );
  }

  static double _cents(double value) => (value * 100).roundToDouble() / 100;
}
