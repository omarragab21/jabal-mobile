import '../../../cart/domain/entities/cart.dart';
import '../entities/checkout_entities.dart';

/// All the order's arithmetic in one place, so the page only shows numbers.
/// It follows the website: free delivery from the threshold up, and tax on the
/// products after the code.
abstract final class PricingCalculator {
  static CheckoutPricing calculate({
    required Cart cart,
    required CheckoutOptions options,
    PromoDiscount? promo,
  }) {
    final subtotal = cart.subtotal;
    // A code never takes off more than the products cost.
    final discount = (promo?.amount ?? 0).clamp(0, subtotal).toDouble();
    final free =
        options.freeDeliveryThreshold > 0 &&
        subtotal >= options.freeDeliveryThreshold;
    final delivery = cart.isEmpty || free ? 0.0 : options.deliveryFee;
    final tax = _cents((subtotal - discount) * options.taxRate / 100);
    return CheckoutPricing(
      subtotal: subtotal,
      savings: cart.savings,
      promoDiscount: discount,
      deliveryFee: delivery,
      tax: tax,
      taxRate: options.taxRate,
      total: _cents(subtotal - discount + tax + delivery),
    );
  }

  static double _cents(double value) => (value * 100).roundToDouble() / 100;
}
