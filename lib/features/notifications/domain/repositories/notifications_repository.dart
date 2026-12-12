import '../entities/notification_payload.dart';

/// Unified interface over Firebase Cloud Messaging (FCM) and local device
/// notifications.
abstract class NotificationsRepository {
  /// Initializes local notifications + FCM listeners and requests OS
  /// notification permissions.
  Future<void> initialize({
    required void Function(NotificationPayload payload) onNotificationTap,
  });

  /// Returns the current FCM registration token, or null if unavailable.
  Future<String?> getToken();

  /// Starts or stops receiving pushes from the server (the Settings switch).
  Future<void> setPushEnabled(bool enabled);

  /// Joins / leaves an FCM topic. Never throws: a failure only means no push.
  Future<void> subscribeToTopic(String topic);
  Future<void> unsubscribeFromTopic(String topic);

  /// Emits whenever the device's FCM registration token is rotated.
  Stream<String> get onTokenRefresh;

  /// Displays a local notification immediately on the device.
  Future<void> showLocal(AppNotificationMessage message);

  /// If the app was launched from a terminated state by tapping a notification,
  /// returns its parsed payload once.
  Future<NotificationPayload?> getInitialLaunchPayload();

  Future<void> dispose();
}
