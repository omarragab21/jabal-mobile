import 'dart:convert';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';

/// Persists the last known status of each order so status transitions can
/// trigger local notifications on refresh without spamming on first load.
class OrderStatusTracker {
  OrderStatusTracker(this._storage);

  final LocalStorage _storage;

  /// Records the initial status of a newly placed order so its very first
  /// server transition (e.g. pending -> confirmed) is detected.
  Future<void> recordInitial(String orderId, OrderStatus status) async {
    final map = _readMap() ?? <String, String>{};
    map[orderId] = status.key;
    await _writeMap(map);
  }

  /// Compares [orders] against the stored snapshot, persists the latest
  /// statuses, and returns the orders whose status changed.
  Future<List<Order>> detectChanges(List<Order> orders) async {
    final previous = _readMap();
    if (previous == null) {
      // First load for this session: seed silently without notifying.
      final initial = <String, String>{
        for (final order in orders) order.id: order.status.key,
      };
      await _writeMap(initial);
      return const [];
    }

    final changed = <Order>[];
    final next = Map<String, String>.from(previous);
    for (final order in orders) {
      final oldStatus = previous[order.id];
      if (oldStatus != null && oldStatus != order.status.key) {
        changed.add(order);
      }
      next[order.id] = order.status.key;
    }

    await _writeMap(next);
    return changed;
  }

  Future<void> clear() => _storage.remove(StorageKeys.orderStatusSnapshot);

  Map<String, String>? _readMap() {
    final raw = _storage.getString(StorageKeys.orderStatusSnapshot);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        );
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _writeMap(Map<String, String> map) =>
      _storage.setString(StorageKeys.orderStatusSnapshot, jsonEncode(map));
}
