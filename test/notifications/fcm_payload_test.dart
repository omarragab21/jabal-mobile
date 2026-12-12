import 'dart:async';
import 'dart:convert';

import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/features/notifications/data/datasources/firebase_messaging_data_source.dart';
import 'package:dr_jabel/features/notifications/data/datasources/local_notifications_data_source.dart';
import 'package:dr_jabel/features/notifications/domain/entities/notification_payload.dart';
import 'package:dr_jabel/features/notifications/notifications_module.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the backend will send through FCM, in each of the three situations:
/// the app open (`onMessage`), the app in the background and the notification
/// tapped (`onMessageOpenedApp`), and the app closed and the notification
/// tapped (`getInitialMessage`).
class _FakeFcm implements FirebaseMessagingDataSource {
  final foreground = StreamController<RemoteMessage>.broadcast();
  final opened = StreamController<RemoteMessage>.broadcast();
  final registered = StreamController<String>.broadcast();
  RemoteMessage? initial;
  final pushCalls = <bool>[];
  String? token;
  var tokenReads = 0;
  Object? pushError;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> setPushEnabled(bool enabled) async {
    if (pushError != null) throw pushError!;
    pushCalls.add(enabled);
  }

  final topicCalls = <String>[];

  @override
  Future<void> subscribeToTopic(String topic) async =>
      topicCalls.add('+$topic');

  @override
  Future<void> unsubscribeFromTopic(String topic) async =>
      topicCalls.add('-$topic');

  @override
  Future<String?> getToken() async {
    tokenReads++;
    return token;
  }

  @override
  Stream<String> get onTokenRefresh => registered.stream;

  @override
  Stream<RemoteMessage> get onMessage => foreground.stream;

  @override
  Stream<RemoteMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<RemoteMessage?> getInitialMessage() async => initial;
}

class _FakeLocal implements LocalNotificationsDataSource {
  final shown = <AppNotificationMessage>[];

  @override
  Future<void> initialize({
    required void Function(String? payload) onSelectNotification,
  }) async {}

  @override
  Future<void> show(AppNotificationMessage message) async => shown.add(message);

  @override
  Future<String?> getLaunchPayload() async => null;
}

/// Builds the message FCM delivers for a JSON body sent by the backend.
RemoteMessage _fcm(Map<String, dynamic> json, {String id = 'm1'}) {
  final data = {
    for (final e in (json['data'] as Map? ?? {}).entries)
      e.key.toString(): e.value.toString(),
  };
  final notification = json['notification'] as Map?;
  return RemoteMessage.fromMap({
    'messageId': id,
    'data': data,
    'notification': ?notification,
  });
}

/// The request body the backend sends to FCM (HTTP v1 `message`).
const _statusChanged = {
  'notification': {
    'title': 'تحديث حالة الطلب',
    'body': 'تم شحن طلبك رقم #ORD-DWKD7LUIRP',
  },
  'data': {
    'type': 'order_status_changed',
    'order_id': '19',
    'status': 'shipped',
  },
};

Future<
  ({
    NotificationsModule module,
    _FakeFcm fcm,
    _FakeLocal local,
    List<String> opened,
    SharedPrefsStorage storage,
  })
>
_start({
  Map<String, Object> prefs = const {},
  RemoteMessage? launchMessage,
  String? token,
  String Function()? language,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final storage = await SharedPrefsStorage.create();
  final fcm = _FakeFcm()
    ..initial = launchMessage
    ..token = token;
  final local = _FakeLocal();
  final opened = <String>[];
  final module = NotificationsModule(
    storage,
    languageCode: language ?? () => 'ar',
    onOpenOrderDetails: opened.add,
    messaging: fcm,
    local: local,
  );
  await module.initialize();
  return (
    module: module,
    fcm: fcm,
    local: local,
    opened: opened,
    storage: storage,
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  group('FCM JSON the backend sends', () {
    test('a push with a notification block shows its title and body', () async {
      final t = await _start();

      t.fcm.foreground.add(_fcm(_statusChanged));
      await _flush();

      expect(t.local.shown, hasLength(1));
      final shown = t.local.shown.single;
      expect(shown.title, 'تحديث حالة الطلب');
      expect(shown.body, 'تم شحن طلبك رقم #ORD-DWKD7LUIRP');
      expect(shown.payload.orderId, '19');
      expect(shown.payload.kind, NotificationKind.orderStatusChanged);
      expect(shown.payload.status, 'shipped');
    });

    test('a data-only push takes title and body from data', () async {
      final t = await _start();

      t.fcm.foreground.add(
        _fcm({
          'data': {
            'title': 'Order update',
            'body': 'Your order is on the way',
            'order_id': '19',
            'type': 'order_status_changed',
          },
        }),
      );
      await _flush();

      expect(t.local.shown.single.title, 'Order update');
      expect(t.local.shown.single.body, 'Your order is on the way');
      expect(t.local.shown.single.payload.orderId, '19');
    });

    test('the order id is read from order_id, orderId, order or id', () {
      for (final key in ['order_id', 'orderId', 'order', 'id']) {
        expect(
          NotificationPayload.fromDataMap({key: '42'}).orderId,
          '42',
          reason: key,
        );
      }
    });

    test('the same JSON as a string parses to the same payload', () {
      final raw = jsonEncode(_statusChanged['data']);
      final payload = NotificationPayload.fromJsonString(raw)!;
      expect(payload.orderId, '19');
      expect(payload.kind, NotificationKind.orderStatusChanged);
      expect(payload.status, 'shipped');
    });

    test('event names the backend may use map to the right kind', () {
      for (final type in ['order_received', 'order_placed']) {
        expect(
          NotificationPayload.fromDataMap({'type': type}).kind,
          NotificationKind.orderReceived,
        );
      }
      for (final type in [
        'order_status_changed',
        'order_status',
        'order_updated',
      ]) {
        expect(
          NotificationPayload.fromDataMap({'type': type}).kind,
          NotificationKind.orderStatusChanged,
        );
      }
      expect(
        NotificationPayload.fromDataMap({'type': 'promo'}).kind,
        NotificationKind.unknown,
      );
    });

    test('a push with no title and no body shows nothing', () async {
      final t = await _start();

      t.fcm.foreground.add(
        _fcm({
          'data': {'order_id': '19'},
        }),
      );
      await _flush();

      expect(t.local.shown, isEmpty);
    });
  });

  group('app open (foreground)', () {
    test('is not shown when notifications are switched off', () async {
      final t = await _start(prefs: {StorageKeys.notificationsEnabled: false});

      t.fcm.foreground.add(_fcm(_statusChanged));
      await _flush();

      expect(t.local.shown, isEmpty);
    });

    test('each push is its own notification', () async {
      final t = await _start();

      t.fcm.foreground
        ..add(_fcm(_statusChanged, id: 'a'))
        ..add(_fcm(_statusChanged, id: 'b'));
      await _flush();

      expect(t.local.shown, hasLength(2));
      expect(t.local.shown[0].id, isNot(t.local.shown[1].id));
    });
  });

  group('app in the background, notification tapped', () {
    test('opens the order once the app is ready', () async {
      final t = await _start();
      t.module.markNavigationReady();

      t.fcm.opened.add(_fcm(_statusChanged));
      await _flush();

      expect(t.opened, ['19']);
    });

    test('a push without an order id opens nothing', () async {
      final t = await _start();
      t.module.markNavigationReady();

      t.fcm.opened.add(
        _fcm({
          'notification': {'title': 'Sale', 'body': '20% off'},
          'data': {'type': 'push'},
        }),
      );
      await _flush();

      expect(t.opened, isEmpty);
    });
  });

  group('app closed, notification tapped', () {
    test('the order opens as soon as the app is ready, not before', () async {
      final t = await _start(launchMessage: _fcm(_statusChanged));

      expect(t.opened, isEmpty, reason: 'the shell is not mounted yet');
      t.module.markNavigationReady();
      expect(t.opened, ['19']);
    });

    test('it opens only once', () async {
      final t = await _start(launchMessage: _fcm(_statusChanged));

      t.module.markNavigationReady();
      t.module.markNavigationReady();

      expect(t.opened, ['19']);
    });
  });

  group('Settings switch: notifications OFF', () {
    const off = {StorageKeys.notificationsEnabled: false};

    test('a foreground push is not shown while the switch is off', () async {
      final t = await _start(prefs: off);

      t.fcm.foreground.add(_fcm(_statusChanged));
      t.fcm.foreground.add(
        _fcm({
          'data': {'title': 'T', 'body': 'B'},
        }, id: 'm2'),
      );
      await _flush();

      expect(t.local.shown, isEmpty);
    });

    test('flipping the switch takes effect at once, both ways', () async {
      final t = await _start();

      await t.storage.setBool(StorageKeys.notificationsEnabled, false);
      t.fcm.foreground.add(_fcm(_statusChanged, id: 'a'));
      await _flush();
      expect(t.local.shown, isEmpty);

      await t.storage.setBool(StorageKeys.notificationsEnabled, true);
      t.fcm.foreground.add(_fcm(_statusChanged, id: 'b'));
      await _flush();
      expect(t.local.shown, hasLength(1));

      await t.storage.setBool(StorageKeys.notificationsEnabled, false);
      t.fcm.foreground.add(_fcm(_statusChanged, id: 'c'));
      await _flush();
      expect(t.local.shown, hasLength(1));
    });

    test('the "order received" alert after checkout is not shown', () async {
      final t = await _start(prefs: off);

      await t.module.notifyOrderReceived(orderId: '7', orderNumber: 'ORD-7');

      expect(t.local.shown, isEmpty);
    });

    test('the app does not register with FCM at start-up', () async {
      final t = await _start(prefs: off, token: 'fid-1');

      expect(t.fcm.tokenReads, 0);
      expect(t.fcm.pushCalls, [false]);
      expect(t.module.cachedToken, isNull);
    });

    test(
      'with the switch on, start-up registers and keeps the token',
      () async {
        final t = await _start(token: 'fid-1');

        expect(t.fcm.tokenReads, 1);
        expect(t.fcm.pushCalls, isEmpty);
        expect(t.module.cachedToken, 'fid-1');
      },
    );

    test('turning it off unregisters the device from FCM', () async {
      final t = await _start(token: 'fid-1');

      await t.module.setEnabled(false);

      expect(t.fcm.pushCalls, [false]);
    });

    test(
      'turning it back on registers again and stores the new token',
      () async {
        final t = await _start(prefs: off);
        t.fcm.token = 'fid-2';

        await t.module.setEnabled(true);

        expect(t.fcm.pushCalls, [false, true]);
        expect(t.module.cachedToken, 'fid-2');
      },
    );

    test('a failing FCM call never throws into the Settings screen', () async {
      final t = await _start();
      t.fcm.pushError = StateError('no network');

      await t.module.setEnabled(false);
      await t.module.setEnabled(true);
    });

    test('status-change alerts from polling stay off by default', () async {
      // The server pushes these; the app raising its own would show two.
      final t = await _start();

      await t.module.syncOrderStatuses(const []);

      expect(t.local.shown, isEmpty);
    });

    test(
      'tapping a notification that is already in the tray still opens the order',
      () async {
        final t = await _start(prefs: off);
        t.module.markNavigationReady();

        t.fcm.opened.add(_fcm(_statusChanged));
        await _flush();

        expect(t.opened, ['19']);
      },
    );
  });

  group('Language of the notifications', () {
    test(
      'the local alert follows the language chosen at that moment',
      () async {
        var lang = 'ar';
        final t = await _start(language: () => lang);

        await t.module.notifyOrderReceived(orderId: '1', orderNumber: 'ORD-1');
        lang = 'en';
        await t.module.notifyOrderReceived(orderId: '2', orderNumber: 'ORD-2');

        final arabic = RegExp(r'[؀-ۿ]');
        expect(t.local.shown[0].title, matches(arabic));
        expect(t.local.shown[0].body, matches(arabic));
        expect(t.local.shown[1].title, 'Order Received');
        expect(t.local.shown[1].body, isNot(matches(arabic)));
      },
    );

    test('a pushed text is shown exactly as the backend wrote it', () async {
      final t = await _start(language: () => 'en');

      t.fcm.foreground.add(_fcm(_statusChanged));
      await _flush();

      expect(t.local.shown.single.title, 'تحديث حالة الطلب');
    });
  });
}
