import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../../firebase_options.dart';

/// Top-level FCM background handler. Must remain a top-level function with
/// `@pragma('vm:entry-point')` so the background isolate can invoke it.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
}

/// Platform wrapper around Firebase Cloud Messaging (FCM).
abstract class FirebaseMessagingDataSource {
  Future<void> initialize();
  Future<String?> getToken();

  /// Registers (`true`) or unregisters (`false`) this device with FCM. While
  /// unregistered the server cannot reach it, so the system shows nothing.
  Future<void> setPushEnabled(bool enabled);
  Stream<String> get onTokenRefresh;

  /// Joins / leaves an FCM topic, the address the server pushes to.
  Future<void> subscribeToTopic(String topic);
  Future<void> unsubscribeFromTopic(String topic);
  Stream<RemoteMessage> get onMessage;
  Stream<RemoteMessage> get onMessageOpenedApp;
  Future<RemoteMessage?> getInitialMessage();
}

class FirebaseMessagingDataSourceImpl implements FirebaseMessagingDataSource {
  FirebaseMessagingDataSourceImpl({FirebaseMessaging? messaging})
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<void> initialize() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    // Foreground notifications are rendered through flutter_local_notifications
    // on both Android and iOS so taps always share one routing path without
    // showing duplicate banners on iOS.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: true,
      sound: false,
    );
  }

  @override
  Future<String?> getToken() async {
    await _messaging.register();
    return null;
  }

  @override
  Future<void> setPushEnabled(bool enabled) =>
      enabled ? _messaging.register() : _messaging.unregister();

  @override
  Stream<String> get onTokenRefresh => _messaging.onRegistered;

  @override
  Future<void> subscribeToTopic(String topic) =>
      _messaging.subscribeToTopic(topic);

  @override
  Future<void> unsubscribeFromTopic(String topic) =>
      _messaging.unsubscribeFromTopic(topic);

  @override
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();
}
