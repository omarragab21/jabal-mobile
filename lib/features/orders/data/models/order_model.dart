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
      cancelReason: status.isCancelled ? _cancelReason(json) : null,
      timeline: _timeline(
        status,
        createdAt: createdAt,
        paymentTime: _date(json['payment_time']),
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
      OrderStatus.parse(JsonReader.string(value));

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
      optionsLabel: _options(json['variant_details']),
      note: JsonReader.stringOrNull(json['description']),
    );
  }

  /// The names of the bought version's options; null for a plain product.
  static String? _options(Object? details) {
    final names = [
      for (final option in JsonReader.mapList(details))
        ?JsonReader.stringOrNull(option['option_name']),
    ];
    return names.isEmpty ? null : names.join(' · ');
  }

  /// The six steps of the site's tracking card, in order. Which one the order
  /// has reached comes from its status, falling back on the recorded dates.
  static List<OrderTimelineStep> _timeline(
    OrderStatus status, {
    required DateTime createdAt,
    DateTime? paymentTime,
    DateTime? updatedAt,
    DateTime? shippedAt,
    DateTime? deliveredAt,
  }) {
    final rank = status.rank > 0
        ? status.rank
        : deliveredAt != null
        ? 6
        : shippedAt != null
        ? 4
        : 1;
    TimelineStepState at(int step) => rank >= step
        ? (rank == step && step < 6
              ? TimelineStepState.active
              : TimelineStepState.completed)
        : TimelineStepState.pending;
    DateTime? time(int step, DateTime? own) =>
        at(step) == TimelineStepState.pending
        ? null
        : own ?? (step == 1 ? createdAt : updatedAt);
    return [
      for (final (step, kind, own) in [
        (1, TimelineStepKind.received, createdAt),
        (2, TimelineStepKind.confirmed, paymentTime),
        (3, TimelineStepKind.processing, updatedAt),
        (4, TimelineStepKind.shipped, shippedAt),
        (5, TimelineStepKind.inTransit, shippedAt),
        (6, TimelineStepKind.delivered, deliveredAt),
      ])
        OrderTimelineStep(kind: kind, state: at(step), time: time(step, own)),
    ];
  }

  /// The reason a cancelled order carries: its own field, or the block the
  /// dashboard also writes into the notes.
  static String? _cancelReason(Map<String, dynamic> json) {
    for (final key in const [
      'cancellation_reason',
      'cancel_reason',
      'cancelled_reason',
    ]) {
      final value = JsonReader.stringOrNull(json[key]);
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    final match = RegExp(
      r'\[MG-CANCEL\]([\s\S]*?)\[/MG-CANCEL\]',
    ).firstMatch(JsonReader.string(json['notes']));
    final text = match?.group(1)?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
