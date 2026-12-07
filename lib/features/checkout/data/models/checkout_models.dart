import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/checkout_entities.dart';

/// Between the API's JSON and the checkout entities.
abstract final class CheckoutModels {
  /// From the store settings.
  static CheckoutOptions options(Map<String, dynamic> settings) {
    double amount(String key, [String? other]) {
      final value =
          JsonReader.decimalOrNull(settings[key]) ??
          (other == null ? null : JsonReader.decimalOrNull(settings[other])) ??
          0;
      return value < 0 ? 0 : value;
    }

    final tax = amount('vat_percentage', 'tax_rate');
    return CheckoutOptions(
      deliveryFee: amount('default_shipping_cost', 'shipping_cost'),
      freeDeliveryThreshold: amount('free_delivery_threshold'),
      // A percentage as the server uses it (14 is 14%, 0.5 is 0.5%): the order
      // tax is subtotal * rate / 100, as on the website.
      taxRate: tax,
    );
  }

  static PromoDiscount promo(Map<String, dynamic> json, String code) =>
      PromoDiscount(
        code: JsonReader.string(json['code'], code),
        amount: JsonReader.decimal(json['discount_amount']),
      );

  static Map<String, dynamic> orderBody(PlaceOrderRequest request) => {
    'items': [
      for (final line in request.lines)
        {
          'product_id': line.productId,
          'quantity': line.quantity,
          'description': ?line.note,
        },
    ],
    'shipping_address': request.shippingAddress,
    'billing_address': request.shippingAddress,
    'payment_method': 'cash_on_delivery',
    'shipping_cost': request.shippingCost,
    'coupon_code': ?request.promoCode,
    'notes': ?request.notes,
  };

  static PlacedOrder placedOrder(Map<String, dynamic> json) => PlacedOrder(
    id: JsonReader.string(json['id']),
    number: JsonReader.string(json['order_number']),
  );
}
