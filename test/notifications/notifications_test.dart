import 'package:dr_jabel/core/localization/app_localization.dart';
import 'package:dr_jabel/core/localization/locale_service.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/features/notifications/domain/entities/notification_payload.dart';
import 'package:dr_jabel/features/notifications/notifications_module.dart';
import 'package:dr_jabel/features/orders/data/models/order_model.dart';
import 'package:dr_jabel/main.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_checkout.dart';
import '../fakes/fake_notifications.dart';
import '../fakes/fake_orders.dart';
import '../fakes/mock_cart_catalogue.dart';
import '../fakes/mock_home_remote_data_source.dart';
import '../fakes/mock_places_remote_data_source.dart';
import '../fakes/mock_product_details_remote_data_source.dart';
import '../fakes/mock_search_remote_data_source.dart';
import '../fakes/static_legal_data_source.dart';
import '../helpers/fake_map.dart';
import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};

void main() {
  group('NotificationsModule unit tests', () {
    Future<(NotificationsModule, FakeNotificationsRepository)> topicModule({
      bool enabled = true,
    }) async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.languageCode: 'ar',
        StorageKeys.notificationsEnabled: enabled,
      });
      final repo = FakeNotificationsRepository();
      final module = NotificationsModule(
        await SharedPrefsStorage.create(),
        languageCode: () => 'ar',
        onOpenOrderDetails: (_) {},
        repository: repo,
      );
      return (module, repo);
    }

    test('signing in joins the customer topic user_<id>', () async {
      final (module, repo) = await topicModule();
      module.sessionChanged(true, userId: '91');
      await Future<void>.delayed(Duration.zero);
      expect(repo.topicCalls, ['+user_91']);
    });

    test('another customer on the phone leaves the previous topic', () async {
      final (module, repo) = await topicModule();
      module.sessionChanged(true, userId: '91');
      await Future<void>.delayed(Duration.zero);
      module.sessionChanged(true, userId: '7');
      await Future<void>.delayed(Duration.zero);
      expect(repo.topicCalls, ['+user_91', '-user_91', '+user_7']);
    });

    test('signing out leaves the topic', () async {
      final (module, repo) = await topicModule();
      module.sessionChanged(true, userId: '91');
      await Future<void>.delayed(Duration.zero);
      module.sessionChanged(false);
      await Future<void>.delayed(Duration.zero);
      expect(repo.topicCalls, ['+user_91', '-user_91']);
    });

    test('notifications off: no topic is joined', () async {
      final (module, repo) = await topicModule(enabled: false);
      module.sessionChanged(true, userId: '91');
      await Future<void>.delayed(Duration.zero);
      expect(repo.topicCalls, isEmpty);
    });

    test(
      'notifies when an order is received and attaches order_id payload',
      () async {
        SharedPreferences.setMockInitialValues({
          StorageKeys.languageCode: 'ar',
          StorageKeys.notificationsEnabled: true,
        });
        final storage = await SharedPrefsStorage.create();
        final repo = FakeNotificationsRepository();
        final opened = <String>[];

        final module = NotificationsModule(
          storage,
          languageCode: () => 'ar',
          onOpenOrderDetails: opened.add,
          repository: repo,
        );

        await module.initialize();
        module.markNavigationReady();

        await module.notifyOrderReceived(orderId: '42', orderNumber: 'ORD-42');

        expect(repo.shown, hasLength(1));
        expect(repo.shown.single.title, 'تم استلام طلبك بنجاح');
        expect(repo.shown.single.body, contains('ORD-42'));
        expect(repo.shown.single.payload.orderId, '42');
        expect(repo.shown.single.payload.kind, NotificationKind.orderReceived);

        // Tapping that notification opens order details for ID 42.
        repo.simulateTap(repo.shown.single.payload);
        expect(opened, ['42']);
      },
    );

    test(
      'detects order status transitions without spamming initial load',
      () async {
        SharedPreferences.setMockInitialValues({
          StorageKeys.languageCode: 'ar',
          StorageKeys.notificationsEnabled: true,
        });
        final storage = await SharedPrefsStorage.create();
        final repo = FakeNotificationsRepository();

        final module = NotificationsModule(
          storage,
          languageCode: () => 'ar',
          onOpenOrderDetails: (_) {},
          repository: repo,
          localStatusAlerts: true,
        );

        final pending = OrderModel.fromJson(
          orderJson(id: 99, number: 'ORD-99', status: 'pending'),
          'ar',
        );
        final delivered = OrderModel.fromJson(
          orderJson(id: 99, number: 'ORD-99', status: 'delivered'),
          'ar',
        );

        // First load seeds the snapshot silently.
        await module.syncOrderStatuses([pending]);
        expect(repo.shown, isEmpty);

        // Status changed from pending -> completed/delivered: triggers notification.
        await module.syncOrderStatuses([delivered]);
        expect(repo.shown, hasLength(1));
        expect(repo.shown.single.title, 'تم استلام وتسليم الطلب');
        expect(repo.shown.single.body, contains('ORD-99'));
        expect(repo.shown.single.payload.orderId, '99');

        // Re-fetching with the same status does not duplicate.
        await module.syncOrderStatuses([delivered]);
        expect(repo.shown, hasLength(1));
      },
    );

    test('respects notifications_enabled toggle in settings', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.notificationsEnabled: false,
      });
      final storage = await SharedPrefsStorage.create();
      final repo = FakeNotificationsRepository();

      final module = NotificationsModule(
        storage,
        languageCode: () => 'en',
        onOpenOrderDetails: (_) {},
        repository: repo,
      );

      await module.notifyOrderReceived(orderId: '55', orderNumber: 'ORD-55');
      expect(repo.shown, isEmpty);
    });

    test(
      'queues terminated-state launch payload until navigation is ready',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = await SharedPrefsStorage.create();
        final repo = FakeNotificationsRepository(
          launchPayload: const NotificationPayload(
            orderId: '77',
            kind: NotificationKind.orderStatusChanged,
          ),
        );
        final opened = <String>[];

        final module = NotificationsModule(
          storage,
          languageCode: () => 'ar',
          onOpenOrderDetails: opened.add,
          repository: repo,
        );

        await module.initialize();
        expect(opened, isEmpty);

        module.markNavigationReady();
        expect(opened, ['77']);
      },
    );
  });

  group('Notification tap -> OrderDetails routing', () {
    testWidgets('tapping a notification opens OrderDetailsPage by order ID', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues(_session);
      await EasyLocalization.ensureInitialized();
      final storage = await SharedPrefsStorage.create();
      final service = LocaleService(storage);
      final account = FakeAccount();
      final fakeNotifications = FakeNotificationsRepository();
      final ordersRemote = FakeOrdersRemote([
        orderJson(id: 15, number: 'ORD-TEST000015', status: 'processing'),
      ]);

      final router = buildAppRouter(
        // No real request for the dashboard's mobile settings in tests.
        fetchAppearance: () async => const {'data': {}},
        storage,
        authRemote: FakeAuthRemote(account),
        profileRemote: FakeProfileRemote(account),
        addressRemote: FakeAddressRemote(),
        wishlistRemote: FakeWishlistRemote(),
        checkoutRemote: FakeCheckoutRemote(),
        ordersRemote: ordersRemote,
        notificationsRepository: fakeNotifications,
        productRemote: const MockProductDetailsRemoteDataSource(
          latency: Duration.zero,
        ),
        searchRemote: const MockSearchRemoteDataSource(latency: Duration.zero),
        cartCatalogue: const MockCartCatalogue(latency: Duration.zero),
        legalSource: const StaticLegalDataSource(),
        homeRemote: const MockHomeRemoteDataSource(latency: Duration.zero),
        storeInfoRemote: const FakeStoreInfoRemote(),
        readVersion: () async => '1.0.0',
        placesRemote: const MockPlacesRemoteDataSource(latency: Duration.zero),
        mapBuilder: FakeMapCanvas.build,
        animations: false,
      );
      await router.notifications.initialize();

      await tester.pumpWidget(
        AppLocalization.wrap(
          startLocale: service.load(),
          assetLoader: const FileAssetLoader(),
          child: MyApp(router: router, localeService: service),
        ),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);

      // Simulate tapping an order notification while on the main screen.
      fakeNotifications.simulateTap(
        const NotificationPayload(
          orderId: '15',
          kind: NotificationKind.orderReceived,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تفاصيل الطلب'), findsOneWidget);
      expect(find.text('جبل فيتامين سي'), findsOneWidget);
    });
  });
}
