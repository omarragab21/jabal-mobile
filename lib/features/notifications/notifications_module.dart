import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/storage/local_storage.dart';
import '../../core/storage/storage_keys.dart';
import '../orders/domain/entities/order.dart';
import '../orders/domain/entities/order_status.dart';
import 'data/datasources/firebase_messaging_data_source.dart';
import 'data/datasources/local_notifications_data_source.dart';
import 'data/datasources/order_notification_formatter.dart';
import 'data/datasources/order_status_tracker.dart';
import 'data/repositories/notifications_repository_impl.dart';
import 'domain/entities/notification_payload.dart';
import 'domain/repositories/notifications_repository.dart';

/// Standalone notifications feature module: owns Firebase Cloud Messaging
/// (FCM), local notifications, order status change notifications, and deep-link
/// routing to Order Details when a notification is tapped.
class NotificationsModule {
  NotificationsModule(
    this._storage, {
    required String Function() languageCode,
    required void Function(String orderId) onOpenOrderDetails,
    NotificationsRepository? repository,
    FirebaseMessagingDataSource? messaging,
    LocalNotificationsDataSource? local,
    this.onTokenAvailable,
    this.localStatusAlerts = false,
  }) : _languageCode = languageCode,
       _onOpenOrderDetails = onOpenOrderDetails,
       _tracker = OrderStatusTracker(_storage) {
    _repository =
        repository ??
        NotificationsRepositoryImpl(
          messaging: messaging ?? FirebaseMessagingDataSourceImpl(),
          local: local ?? FlutterLocalNotificationsDataSource(),
          isEnabled: () => isNotificationsEnabled,
        );
  }

  final LocalStorage _storage;
  final String Function() _languageCode;
  final void Function(String orderId) _onOpenOrderDetails;
  final OrderStatusTracker _tracker;
  final Future<void> Function(String token)? onTokenAvailable;

  /// Whether the app itself raises a notification when polling sees an order
  /// status change. Off by default: the backend pushes these through FCM, so
  /// turning it on would show every change twice.
  final bool localStatusAlerts;

  late final NotificationsRepository _repository;

  StreamSubscription<String>? _tokenSub;
  bool _initialized = false;
  bool _navigationReady = false;
  String? _pendingOrderId;

  /// Mirrors the user's toggle in `SettingsPage` (enabled by default).
  bool get isNotificationsEnabled =>
      _storage.getBool(StorageKeys.notificationsEnabled) ?? true;

  /// Last cached FCM registration token, if retrieved.
  String? get cachedToken => _storage.getString(StorageKeys.fcmToken);

  /// Initializes local notifications + FCM listeners and captures any
  /// notification that launched the app from a terminated state.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _repository.initialize(onNotificationTap: handlePayload);

    // Only register with FCM while notifications are on; otherwise the device
    // stays unreachable for pushes until the user turns them back on.
    if (isNotificationsEnabled) {
      final token = await _repository.getToken();
      if (token != null && token.isNotEmpty) {
        await _persistToken(token);
      }
    } else {
      await _repository.setPushEnabled(false);
    }

    _tokenSub = _repository.onTokenRefresh.listen((refreshed) {
      if (refreshed.isNotEmpty) {
        unawaited(_persistToken(refreshed));
      }
    });

    final launchPayload = await _repository.getInitialLaunchPayload();
    if (launchPayload != null) {
      handlePayload(launchPayload);
    }
  }

  /// Applies the Settings switch: turning it off unregisters the device from
  /// FCM (so background pushes stop too); turning it on registers it again.
  Future<void> setEnabled(bool enabled) async {
    if (!enabled) {
      await _repository.setPushEnabled(false);
      return;
    }
    await _repository.setPushEnabled(true);
    final topic = _storage.getString(StorageKeys.pushTopic);
    if (topic != null) await _repository.subscribeToTopic(topic);
    final token = await _repository.getToken();
    if (token != null && token.isNotEmpty) await _persistToken(token);
  }

  /// Called once the main authenticated shell is mounted so any notification
  /// that launched the app from terminated state can route immediately.
  void markNavigationReady() {
    _navigationReady = true;
    final pending = _pendingOrderId;
    if (pending != null) {
      _pendingOrderId = null;
      _onOpenOrderDetails(pending);
    }
  }

  /// Routes a tapped notification payload to Order Details if it carries an
  /// order id (or queues it until navigation is ready).
  void handlePayload(NotificationPayload payload) {
    if (!payload.hasOrderId) return;
    final orderId = payload.orderId!;
    if (_navigationReady) {
      _onOpenOrderDetails(orderId);
    } else {
      _pendingOrderId = orderId;
    }
  }

  /// Triggered immediately after checkout confirms a new order so the customer
  /// receives an "Order Received" notification and the tracker records its
  /// initial status for future transitions.
  Future<void> notifyOrderReceived({
    required String orderId,
    required String orderNumber,
  }) async {
    await _tracker.recordInitial(orderId, OrderStatus.pending);
    if (!isNotificationsEnabled) return;
    final message = OrderNotificationFormatter.orderReceived(
      orderId: orderId,
      orderNumber: orderNumber,
      languageCode: _languageCode(),
    );
    await _repository.showLocal(message);
  }

  /// Compares freshly fetched [orders] with the last known status snapshot and
  /// triggers a local notification for every order whose status changed (e.g.
  /// confirmed, processing, shipped, delivered/received, cancelled). Only when
  /// [localStatusAlerts] is on; otherwise FCM is the single source of these.
  Future<void> syncOrderStatuses(List<Order> orders) async {
    if (!localStatusAlerts) return;
    final changed = await _tracker.detectChanges(orders);
    if (!isNotificationsEnabled || changed.isEmpty) return;
    final lang = _languageCode();
    for (final order in changed) {
      final message = OrderNotificationFormatter.orderStatusChanged(
        order: order,
        languageCode: lang,
      );
      await _repository.showLocal(message);
    }
  }

  /// Clears per-customer order status snapshots when the user signs out.
  void sessionChanged(bool signedIn, {String? userId}) {
    unawaited(_syncTopic(signedIn ? userId : null));
    if (!signedIn) {
      _navigationReady = false;
      _pendingOrderId = null;
      unawaited(_tracker.clear());
    }
  }

  /// The topic the server pushes this customer's order updates to.
  static String topicFor(String userId) => 'user_$userId';

  /// Subscribes to the signed-in customer's topic (`user_<id>`) and leaves the
  /// previous one, so a pushed update never reaches the next person to use the
  /// phone. `null` leaves without joining another.
  Future<void> _syncTopic(String? userId) async {
    final next = userId == null || userId.isEmpty ? null : topicFor(userId);
    final current = _storage.getString(StorageKeys.pushTopic);
    if (current != null && current != next) {
      await _repository.unsubscribeFromTopic(current);
      await _storage.remove(StorageKeys.pushTopic);
    }
    if (next != null && isNotificationsEnabled) {
      await _repository.subscribeToTopic(next);
      await _storage.setString(StorageKeys.pushTopic, next);
    }
  }

  Future<void> _persistToken(String token) async {
    await _storage.setString(StorageKeys.fcmToken, token);
    if (kDebugMode) {
      debugPrint('FCM token ready: $token');
    }
    if (onTokenAvailable != null) {
      await onTokenAvailable!(token);
    }
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
    await _repository.dispose();
  }
}
