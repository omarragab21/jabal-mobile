import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../domain/entities/notification_payload.dart';

/// High-importance Android channel shared with AndroidManifest.xml's
/// `com.google.firebase.messaging.default_notification_channel_id`.
const String kDefaultNotificationChannelId = 'jabal_high_importance';
const String kDefaultNotificationChannelName = 'Order Updates';
const String kDefaultNotificationChannelDescription =
    'Notifications for order confirmation and delivery status updates.';

/// Platform wrapper around `flutter_local_notifications`.
abstract class LocalNotificationsDataSource {
  Future<void> initialize({
    required void Function(String? payload) onSelectNotification,
  });

  Future<void> show(AppNotificationMessage message);

  Future<String?> getLaunchPayload();
}

class FlutterLocalNotificationsDataSource
    implements LocalNotificationsDataSource {
  FlutterLocalNotificationsDataSource({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
        kDefaultNotificationChannelId,
        kDefaultNotificationChannelName,
        description: kDefaultNotificationChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

  @override
  Future<void> initialize({
    required void Function(String? payload) onSelectNotification,
  }) async {
    const androidInit = AndroidInitializationSettings('ic_stat_notification');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        onSelectNotification(response.payload);
      },
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_androidChannel);
    await androidPlugin?.requestNotificationsPermission();

    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);
  }

  @override
  Future<void> show(AppNotificationMessage message) async {
    const androidDetails = AndroidNotificationDetails(
      kDefaultNotificationChannelId,
      kDefaultNotificationChannelName,
      channelDescription: kDefaultNotificationChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    await _plugin.show(
      id: message.id,
      title: message.title,
      body: message.body,
      notificationDetails: details,
      payload: message.payload.toJsonString(),
    );
  }

  @override
  Future<String?> getLaunchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }
}
