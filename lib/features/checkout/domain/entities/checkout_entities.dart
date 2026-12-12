import 'package:equatable/equatable.dart';

/// The store's rules the checkout page needs before it can show prices.
class CheckoutOptions extends Equatable {
  const CheckoutOptions({
    required this.deliveryFee,
    this.freeDeliveryThreshold = 0,
    this.taxRate = 0,
  });

  final double deliveryFee;

  /// Products worth this much or more are delivered free; 0 means never.
  final double freeDeliveryThreshold;

  /// Tax percentage charged on the products after the discount code.
  final double taxRate;

  @override
  List<Object?> get props => [deliveryFee, freeDeliveryThreshold, taxRate];
}

/// A discount code that was accepted: how much it takes off.
class PromoDiscount extends Equatable {
  const PromoDiscount({required this.code, required this.amount, this.quote});

  final String code;
  final double amount;

  /// The server's pricing of the cart with this code, when it was asked.
  final OfferQuote? quote;

  @override
  List<Object?> get props => [code, amount, quote];
}

/// The server's pricing of the cart's offers.
class OfferQuote extends Equatable {
  const OfferQuote({
    required this.grossSubtotal,
    required this.offerDiscount,
    this.couponDiscount,
  });

  final double grossSubtotal;
  final double offerDiscount;

  /// What the discount code takes off; null when the server did not say.
  final double? couponDiscount;

  /// What is still to take off [subtotal]. The product prices already carry a
  /// percentage or amount offer, so only the rest (free items) is left.
  double savingOn(double subtotal) {
    if (offerDiscount <= 0) return 0;
    final saving = subtotal - (grossSubtotal - offerDiscount);
    return (saving.clamp(0, subtotal) * 100).roundToDouble() / 100;
  }

  @override
  List<Object?> get props => [grossSubtotal, offerDiscount, couponDiscount];
}

/// Every amount of the order, as expected before the server confirms it.
class CheckoutPricing extends Equatable {
  const CheckoutPricing({
    required this.subtotal,
    required this.savings,
    required this.promoDiscount,
    required this.deliveryFee,
    required this.tax,
    required this.total,
    this.taxRate = 0,
    this.offerSaving = 0,
  });

  /// The products, after their own discounts.
  final double subtotal;

  /// What the products' own discounts saved (informational).
  final double savings;
  final double promoDiscount;

  /// Free items of a "buy and get" offer, not in the product prices.
  final double offerSaving;
  final double deliveryFee;
  final double tax;

  /// The tax percentage behind [tax], shown in its row's label.
  final double taxRate;

  /// subtotal - offer - promo + tax + delivery.
  final double total;

  @override
  List<Object?> get props => [
    subtotal,
    savings,
    promoDiscount,
    offerSaving,
    deliveryFee,
    tax,
    taxRate,
    total,
  ];
}

/// One row of the order to place.
class OrderLineRequest extends Equatable {
  const OrderLineRequest({
    required this.productId,
    required this.quantity,
    this.note,
  });

  final int productId;
  final int quantity;

  /// What the customer wrote for this product.
  final String? note;

  @override
  List<Object?> get props => [productId, quantity, note];
}

/// The order the customer confirmed, paid in cash on delivery.
class PlaceOrderRequest extends Equatable {
  const PlaceOrderRequest({
    required this.lines,
    required this.shippingAddress,
    required this.shippingCost,
    this.promoCode,
    this.notes,
  });

  final List<OrderLineRequest> lines;

  /// The place and who receives it, as one text.
  final String shippingAddress;
  final double shippingCost;
  final String? promoCode;

  /// Notes for the courier.
  final String? notes;

  @override
  List<Object?> get props => [
    lines,
    shippingAddress,
    shippingCost,
    promoCode,
    notes,
  ];
}

/// An order the server accepted.
class PlacedOrder extends Equatable {
  const PlacedOrder({required this.id, required this.number});

  final String id;

  /// What the customer sees, `ORD-OQZR27P297`.
  final String number;

  @override
  List<Object?> get props => [id, number];
}
