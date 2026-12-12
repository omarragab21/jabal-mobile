import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/notification_payload.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/firebase_messaging_data_source.dart';
import '../datasources/local_notifications_data_source.dart';

/// Bridges Firebase Cloud Messaging and local notifications into one
/// repository.
class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    required FirebaseMessagingDataSource messaging,
    required LocalNotificationsDataSource local,
    required bool Function() isEnabled,
  }) : _messaging = messaging,
       _local = local,
       _isEnabled = isEnabled;

  final FirebaseMessagingDataSource _messaging;
  final LocalNotificationsDataSource _local;
  final bool Function() _isEnabled;

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  @override
  Future<void> initialize({
    required void Function(NotificationPayload payload) onNotificationTap,
  }) async {
    await _local.initialize(
      onSelectNotification: (raw) {
        final parsed = NotificationPayload.fromJsonString(raw);
        if (parsed != null) onNotificationTap(parsed);
      },
    );

    try {
      await _messaging.initialize();
    } catch (error) {
      // On simulators or environments without Google Play Services / APNs,
      // local notifications still work cleanly.
      if (kDebugMode) {
        debugPrint('FCM initialization skipped: $error');
      }
      return;
    }

    await _foregroundSub?.cancel();
    _foregroundSub = _messaging.onMessage.listen((message) {
      if (!_isEnabled()) return;
      final title =
          message.notification?.title ??
          message.data['title']?.toString() ??
          '';
      final body =
          message.notification?.body ?? message.data['body']?.toString() ?? '';
      if (title.isEmpty && body.isEmpty) return;

      final payload = NotificationPayload.fromDataMap(message.data);
      unawaited(
        _local.show(
          AppNotificationMessage(
            id:
                (message.messageId ?? DateTime.now().toIso8601String())
                    .hashCode &
                0x7fffffff,
            title: title,
            body: body,
            payload: payload,
          ),
        ),
      );
    });

    await _openedAppSub?.cancel();
    _openedAppSub = _messaging.onMessageOpenedApp.listen((message) {
      final payload = NotificationPayload.fromDataMap(message.data);
      onNotificationTap(payload);
    });
  }

  @override
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (error) {
      if (kDebugMode) {
        debugPrint('FCM token unavailable: $error');
      }
      return null;
    }
  }

  @override
  Future<void> setPushEnabled(bool enabled) async {
    try {
      await _messaging.setPushEnabled(enabled);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('FCM ${enabled ? 'register' : 'unregister'} failed: $error');
      }
    }
  }

  @override
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (error) {
      if (kDebugMode) debugPrint('FCM subscribe $topic failed: $error');
    }
  }

  @override
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
    } catch (error) {
      if (kDebugMode) debugPrint('FCM unsubscribe $topic failed: $error');
    }
  }

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Future<void> showLocal(AppNotificationMessage message) async {
    if (!_isEnabled()) return;
    await _local.show(message);
  }

  @override
  Future<NotificationPayload?> getInitialLaunchPayload() async {
    try {
      final initialFcm = await _messaging.getInitialMessage();
      if (initialFcm != null) {
        return NotificationPayload.fromDataMap(initialFcm.data);
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint('FCM getInitialMessage unavailable: $error');
      }
    }

    final rawLocal = await _local.getLaunchPayload();
    return NotificationPayload.fromJsonString(rawLocal);
  }

  @override
  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
  }
}
