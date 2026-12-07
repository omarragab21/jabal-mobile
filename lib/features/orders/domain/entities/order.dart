import 'package:equatable/equatable.dart';

import 'order_status.dart';

/// One product line of an order.
class OrderItem extends Equatable {
  const OrderItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    this.optionsLabel,
    this.note,
  });

  final String id;
  final String name;
  final int quantity;

  /// Unit price paid.
  final double price;

  /// Unit price before a discount; shown struck through when it is higher.
  final double? originalPrice;
  final String? imageUrl;

  /// The version bought (`500 ml · black`).
  final String? optionsLabel;

  /// What the customer wrote for this product (a gift note).
  final String? note;

  bool get hasDiscount => originalPrice != null && originalPrice! > price;

  @override
  List<Object?> get props => [
    id,
    name,
    quantity,
    price,
    originalPrice,
    imageUrl,
    optionsLabel,
    note,
  ];
}

/// Who receives the order and where.
class OrderRecipient extends Equatable {
  const OrderRecipient({required this.name, required this.address});

  final String name;
  final String address;

  @override
  List<Object?> get props => [name, address];
}

enum PaymentMethod { card, cash }

class OrderPayment extends Equatable {
  const OrderPayment({required this.method, required this.paid});

  final PaymentMethod method;
  final bool paid;

  @override
  List<Object?> get props => [method, paid];
}

/// A step of the order's journey, the same six as on the website.
enum TimelineStepKind {
  received,
  confirmed,
  processing,
  shipped,
  inTransit,
  delivered,
}

/// Where a step is: already passed, the one the order is at now, or ahead.
enum TimelineStepState { completed, active, pending }

class OrderTimelineStep extends Equatable {
  const OrderTimelineStep({required this.kind, required this.state, this.time});

  final TimelineStepKind kind;
  final TimelineStepState state;

  /// When the step happened; null when the server did not record it.
  final DateTime? time;

  @override
  List<Object?> get props => [kind, state, time];
}

/// An order as "my orders" and the details page show it.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.status,
    required this.items,
    required this.address,
    required this.payment,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.timeline,
    this.tax = 0,
    this.notes,
    this.cancelReason,
  });

  final String id;

  /// What the customer sees, `ORD-OQZR27P297`.
  final String number;
  final DateTime createdAt;
  final OrderStatus status;
  final List<OrderItem> items;

  /// Where it goes, as written when it was placed.
  final String address;
  final OrderPayment payment;
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double tax;
  final double total;
  final List<OrderTimelineStep> timeline;
  final String? notes;

  /// Why a cancelled order was cancelled; null when none was written.
  final String? cancelReason;

  /// The first product's picture, for the home card.
  String? get coverImageUrl => items.isEmpty ? null : items.first.imageUrl;

  int get itemsCount => items.fold(0, (sum, item) => sum + item.quantity);

  @override
  List<Object?> get props => [
    id,
    number,
    createdAt,
    status,
    items,
    address,
    payment,
    subtotal,
    deliveryFee,
    discount,
    tax,
    total,
    timeline,
    notes,
    cancelReason,
  ];
}
