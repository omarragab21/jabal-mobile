import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_status.dart';

/// [Order] parsed from `/v1/mobile/orders`.
abstract final class OrderModel {
  static Order fromJson(Map<String, dynamic> json, String languageCode) {
    final status = statusOf(json['status']);
    final createdAt =
        _date(json['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0);
    return Order(
      id: JsonReader.string(json['id']),
      number: JsonReader.string(json['order_number']),
      createdAt: createdAt,
      status: status,
      items: [
        for (final item in JsonReader.mapList(json['items']))
          _item(item, languageCode),
      ],
      address: JsonReader.string(json['shipping_address']),
      payment: OrderPayment(
        method: JsonReader.string(json['payment_method']).startsWith('cash')
            ? PaymentMethod.cash
            : PaymentMethod.card,
        paid: JsonReader.string(json['payment_status']) == 'paid',
      ),
      subtotal: JsonReader.decimal(json['subtotal']),
      deliveryFee: JsonReader.decimal(json['shipping_cost']),
      discount: JsonReader.decimal(json['discount']),
      tax: JsonReader.decimal(json['tax_amount']),
      total: JsonReader.decimal(json['total_amount']),
      notes: JsonReader.stringOrNull(json['notes']),
      timeline: _timeline(
        status,
        createdAt: createdAt,
        updatedAt: _date(json['updated_at']),
        shippedAt: _date(json['shipped_at']),
        deliveredAt: _date(json['delivered_at']),
      ),
    );
  }

  /// The server's dates carry their offset; shown in the phone's time.
  static DateTime? _date(Object? value) =>
      DateTime.tryParse(JsonReader.string(value))?.toLocal();

  static OrderStatus statusOf(Object? value) =>
      switch (JsonReader.string(value).toLowerCase()) {
        'confirmed' ||
        'paid_confirmed' ||
        'processing' => OrderStatus.inPreparation,
        'shipped' ||
        'in_transit' ||
        'shipping' ||
        'delivering' ||
        'in_delivery' => OrderStatus.onTheWay,
        'delivered' || 'completed' => OrderStatus.delivered,
        'cancelled' ||
        'failed' ||
        'returned' ||
        'refunded' => OrderStatus.cancelled,
        _ => OrderStatus.pendingApproval,
      };

  static OrderItem _item(Map<String, dynamic> json, String languageCode) {
    final product = JsonReader.map(json['product']);
    final quantity = JsonReader.integer(json['quantity'], 1);
    var price = JsonReader.decimal(json['unit_price']);
    final lineTotal = JsonReader.decimalOrNull(json['total_price']);
    // As on the website: when they disagree, the line total is what was
    // charged.
    if (lineTotal != null &&
        quantity > 0 &&
        (price * quantity - lineTotal).abs() > 0.01) {
      price = lineTotal / quantity;
    }
    final translated = JsonReader.stringOrNull(
      JsonReader.map(
        JsonReader.map(product['translations'])[languageCode],
      )['name'],
    );
    return OrderItem(
      id: JsonReader.string(json['id']),
      name: translated ?? JsonReader.string(json['product_name']),
      quantity: quantity,
      price: price,
      imageUrl: mediaUrl(JsonReader.stringOrNull(product['image_url'])),
      note: JsonReader.stringOrNull(json['description']),
    );
  }

  /// The journey, built from the status and the dates the server records.
  static List<OrderTimelineStep> _timeline(
    OrderStatus status, {
    required DateTime createdAt,
    DateTime? updatedAt,
    DateTime? shippedAt,
    DateTime? deliveredAt,
  }) {
    final received = OrderTimelineStep(
      kind: TimelineStepKind.received,
      state: TimelineStepState.done,
      time: createdAt,
    );
    if (status == OrderStatus.cancelled) {
      return [
        received,
        OrderTimelineStep(
          kind: TimelineStepKind.cancelled,
          state: TimelineStepState.current,
          time: updatedAt,
        ),
      ];
    }
    TimelineStepState at(OrderStatus step) => status.index > step.index
        ? TimelineStepState.done
        : status == step
        ? TimelineStepState.current
        : TimelineStepState.upcoming;
    return [
      received,
      status == OrderStatus.pendingApproval
          ? const OrderTimelineStep(
              kind: TimelineStepKind.awaitingStore,
              state: TimelineStepState.current,
            )
          : OrderTimelineStep(
              kind: TimelineStepKind.preparing,
              state: at(OrderStatus.inPreparation),
            ),
      OrderTimelineStep(
        kind: TimelineStepKind.handedToCourier,
        state: at(OrderStatus.onTheWay),
        time: shippedAt,
      ),
      OrderTimelineStep(
        kind: TimelineStepKind.delivered,
        state: status == OrderStatus.delivered
            ? TimelineStepState.done
            : TimelineStepState.upcoming,
        time: deliveredAt,
      ),
    ];
  }
}
