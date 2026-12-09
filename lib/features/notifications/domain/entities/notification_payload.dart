import 'dart:convert';

import 'package:equatable/equatable.dart';

/// What kind of notification arrived or was triggered locally.
enum NotificationKind { orderReceived, orderStatusChanged, push, unknown }

/// Routing payload attached to both FCM and local notifications.
class NotificationPayload extends Equatable {
  const NotificationPayload({
    this.orderId,
    this.kind = NotificationKind.unknown,
    this.status,
  });

  final String? orderId;
  final NotificationKind kind;
  final String? status;

  bool get hasOrderId => orderId != null && orderId!.trim().isNotEmpty;

  String toJsonString() => jsonEncode({
    if (orderId != null) 'order_id': orderId,
    'type': _kindToWire(kind),
    if (status != null) 'status': status,
  });

  static NotificationPayload? fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return fromDataMap(decoded);
      }
      if (decoded is Map) {
        return fromDataMap(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      // Fall back to treating a bare numeric/string payload as an order id.
      final trimmed = raw.trim();
      if (trimmed.isNotEmpty) {
        return NotificationPayload(orderId: trimmed);
      }
    }
    return null;
  }

  static NotificationPayload fromDataMap(Map<String, dynamic> data) {
    final rawOrderId =
        data['order_id'] ?? data['orderId'] ?? data['order'] ?? data['id'];
    final orderId = rawOrderId?.toString().trim();
    final rawType = (data['type'] ?? data['event'] ?? '').toString().trim();
    final rawStatus = data['status']?.toString().trim();

    return NotificationPayload(
      orderId: (orderId != null && orderId.isNotEmpty) ? orderId : null,
      kind: _parseKind(rawType),
      status: (rawStatus != null && rawStatus.isNotEmpty) ? rawStatus : null,
    );
  }

  static NotificationKind _parseKind(String value) =>
      switch (value.toLowerCase()) {
        'order_received' || 'order_placed' => NotificationKind.orderReceived,
        'order_status_changed' ||
        'order_status' ||
        'order_updated' => NotificationKind.orderStatusChanged,
        'push' => NotificationKind.push,
        _ => NotificationKind.unknown,
      };

  static String _kindToWire(NotificationKind kind) => switch (kind) {
    NotificationKind.orderReceived => 'order_received',
    NotificationKind.orderStatusChanged => 'order_status_changed',
    NotificationKind.push => 'push',
    NotificationKind.unknown => 'unknown',
  };

  @override
  List<Object?> get props => [orderId, kind, status];
}

/// A notification ready to display locally on the device.
class AppNotificationMessage extends Equatable {
  const AppNotificationMessage({
    required this.id,
    required this.title,
    required this.body,
    required this.payload,
  });

  final int id;
  final String title;
  final String body;
  final NotificationPayload payload;

  @override
  List<Object?> get props => [id, title, body, payload];
}
