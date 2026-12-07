import 'dart:ui' show Color;

/// Where an order is in its life, with the same names, colours and ranks as
/// the website and the dashboard.
enum OrderStatus {
  pending(rank: 1, color: Color(0xFF64748B), key: 'pending'),
  confirmed(rank: 2, color: Color(0xFF2563EB), key: 'confirmed'),
  processing(rank: 3, color: Color(0xFFF59E0B), key: 'processing'),
  shipped(rank: 4, color: Color(0xFFF59E0B), key: 'shipped'),
  inTransit(rank: 5, color: Color(0xFFF59E0B), key: 'in_transit'),
  shipping(rank: 5, color: Color(0xFFF59E0B), key: 'shipping'),
  completed(rank: 6, color: Color(0xFF10B981), key: 'completed'),
  cancelled(rank: 0, color: Color(0xFFEF4444), key: 'cancelled'),
  failed(rank: 0, color: Color(0xFFEF4444), key: 'failed'),
  returned(rank: 0, color: Color(0xFF8B5CF6), key: 'returned'),
  refunded(rank: 0, color: Color(0xFF8B5CF6), key: 'refunded');

  const OrderStatus({
    required this.rank,
    required this.color,
    required this.key,
  });

  /// Step of the tracking timeline this status reaches; 0 for a status that
  /// ends the journey early.
  final int rank;
  final Color color;

  /// Translation key suffix (`orders.status.<key>`).
  final String key;

  /// Shown under "current orders" (still moving) rather than "previous".
  bool get isCurrent => rank > 0 && rank < 6;

  /// Whether the order was stopped before reaching the customer.
  bool get isCancelled => this == cancelled;

  /// Maps a server value; anything unknown reads as [pending], like the site.
  static OrderStatus parse(String value) => switch (value.toLowerCase()) {
    'confirmed' || 'paid_confirmed' => confirmed,
    'processing' => processing,
    'shipped' => shipped,
    'in_transit' => inTransit,
    'shipping' || 'delivering' || 'in_delivery' => shipping,
    'delivered' || 'completed' => completed,
    'cancelled' => cancelled,
    'failed' => failed,
    'returned' => returned,
    'refunded' => refunded,
    _ => pending,
  };
}
