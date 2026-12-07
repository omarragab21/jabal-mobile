import 'package:flutter/material.dart';

import '../domain/entities/order_status.dart';

/// Colors of a status chip: the status color on an opaque light tint of itself.
class OrderStatusStyle {
  const OrderStatusStyle({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  static OrderStatusStyle of(OrderStatus status) => OrderStatusStyle(
    background: Color.alphaBlend(
      status.color.withValues(alpha: 0.14),
      Colors.white,
    ),
    foreground: status.color,
  );
}

/// Translation key of a status label.
extension OrderStatusKeys on OrderStatus {
  String get labelKey => 'orders.status.$key';
}
