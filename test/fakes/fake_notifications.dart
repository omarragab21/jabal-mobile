import 'dart:async';

import 'package:dr_jabel/features/notifications/domain/entities/notification_payload.dart';
import 'package:dr_jabel/features/notifications/domain/repositories/notifications_repository.dart';

/// In-memory [NotificationsRepository] for unit and widget tests.
class FakeNotificationsRepository implements NotificationsRepository {
  FakeNotificationsRepository({
    this.token = 'fake-fcm-token',
    this.launchPayload,
  });

  final String? token;
  NotificationPayload? launchPayload;

  final List<AppNotificationMessage> shown = [];
  final StreamController<String> _tokenRefresh =
      StreamController<String>.broadcast();
  void Function(NotificationPayload payload)? _onTap;
  bool initialized = false;

  /// Every value passed to [setPushEnabled], in order.
  final List<bool> pushEnabledCalls = [];

  @override
  Future<void> initialize({
    required void Function(NotificationPayload payload) onNotificationTap,
  }) async {
    initialized = true;
    _onTap = onNotificationTap;
  }

  /// Simulates the user tapping a notification (local or FCM).
  void simulateTap(NotificationPayload payload) => _onTap?.call(payload);

  /// Simulates FCM rotating the registration token.
  void emitTokenRefresh(String newToken) => _tokenRefresh.add(newToken);

  @override
  Future<void> setPushEnabled(bool enabled) async =>
      pushEnabledCalls.add(enabled);

  /// Every topic joined / left, in order (`+topic` / `-topic`).
  final List<String> topicCalls = [];

  @override
  Future<void> subscribeToTopic(String topic) async =>
      topicCalls.add('+$topic');

  @override
  Future<void> unsubscribeFromTopic(String topic) async =>
      topicCalls.add('-$topic');

  @override
  Future<String?> getToken() async => token;

  @override
  Stream<String> get onTokenRefresh => _tokenRefresh.stream;

  @override
  Future<void> showLocal(AppNotificationMessage message) async {
    shown.add(message);
  }

  @override
  Future<NotificationPayload?> getInitialLaunchPayload() async {
    final p = launchPayload;
    launchPayload = null;
    return p;
  }

  @override
  Future<void> dispose() => _tokenRefresh.close();
}
