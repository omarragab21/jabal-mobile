import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/features/home/presentation/widgets/ask_cards.dart';
import 'package:dr_jabel/features/home/presentation/widgets/banner_carousel.dart';
import 'package:dr_jabel/features/orders/data/models/order_model.dart';
import 'package:dr_jabel/features/orders/presentation/widgets/active_order_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_orders.dart';
import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};
const _english = {..._session, StorageKeys.languageCode: 'en'};

Finder get _cards => find.byType(ActiveOrderCard);

/// Pull the home page down, as a customer refreshing it.
Future<void> _pullToRefresh(WidgetTester tester) async {
  final list = find
      .descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.fling(list, const Offset(0, 500), 1500);
  await tester.pumpAndSettle();
}

void main() {
  test('the card picture is the first product\'s', () {
    expect(
      OrderModel.fromJson(orderJson(), 'ar').coverImageUrl,
      'https://example.com/public/storage/products/c.jpg',
    );
    expect(
      OrderModel.fromJson({...orderJson(), 'items': []}, 'ar').coverImageUrl,
      isNull,
    );
  });

  testWidgets('an order in preparation: its card right under the banner', (
    tester,
  ) async {
    await pumpApp(
      tester,
      _session,
      orders: FakeOrdersRemote([
        // Even if the server sends a delivery time, the card does not show it.
        {
          ...orderJson(status: 'processing'),
          'estimated_delivery': '2026-12-06T12:15:00+00:00',
        },
      ]),
    );

    expect(_cards, findsOneWidget);
    expect(find.text('دكتور جبل'), findsOneWidget);
    expect(find.text('قيد التجهيز'), findsOneWidget);
    expect(find.text('رقم الطلب'), findsOneWidget);
    expect(find.text('ORD-TEST000015'), findsOneWidget);
    expect(find.textContaining('دقيقة'), findsNothing);
    expect(find.textContaining('التوصيل المتوقع'), findsNothing);

    final banner = tester.getRect(find.byType(BannerCarousel));
    final card = tester.getRect(_cards);
    final ask = tester.getRect(find.byType(AskCardsRow));
    expect(card.top, greaterThan(banner.bottom));
    expect(card.bottom, lessThan(ask.top));
    // One order: the full width minus the 16 margins, like the design.
    expect(
      card.width,
      closeTo(tester.getSize(find.byType(AskCardsRow)).width, 1),
    );
  });

  testWidgets('only finished orders, or no connection: no card at all', (
    tester,
  ) async {
    final orders = FakeOrdersRemote([
      orderJson(status: 'delivered'),
      orderJson(id: 16, number: 'ORD-X', status: 'cancelled'),
    ]);
    await pumpApp(tester, _session, orders: orders);
    expect(_cards, findsNothing);
    expect(find.byType(AskCardsRow), findsOneWidget);

    orders.failure = const NetworkException();
    await _pullToRefresh(tester);
    expect(_cards, findsNothing);
  });

  testWidgets('several orders scroll sideways, the next one peeking in', (
    tester,
  ) async {
    await pumpApp(
      tester,
      _session,
      orders: FakeOrdersRemote([
        orderJson(status: 'processing'),
        orderJson(id: 16, number: 'ORD-SECOND', status: 'in_transit'),
        orderJson(id: 17, number: 'ORD-OLD', status: 'delivered'),
      ]),
    );

    expect(_cards, findsNWidgets(2));
    expect(find.byKey(const ValueKey('active-orders-strip')), findsOneWidget);
    final screen = tester.getSize(find.byType(Scaffold).first).width;
    // Design sizes are for a 375 wide screen.
    double w(double design) => design * screen / 375;
    final first = tester.getRect(_cards.first);
    final second = tester.getRect(_cards.last);
    // Arabic: the first card starts on the right, 16 from the edge.
    expect(screen - first.right, closeTo(w(16), 0.5));
    expect(first.left - second.right, closeTo(w(8), 0.5));
    expect(second.left, lessThan(0));
    expect(second.right, closeTo(w(32), 0.5));
  });

  testWidgets('tapping a card opens that order', (tester) async {
    await pumpApp(tester, _session, orders: FakeOrdersRemote([orderJson()]));

    await tester.tap(_cards);
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الطلب'), findsOneWidget);
    expect(find.text('تتبع الطلب'), findsOneWidget);
  });

  testWidgets('a status changed on the dashboard shows after a refresh', (
    tester,
  ) async {
    final orders = FakeOrdersRemote([orderJson()]);
    await pumpApp(tester, _session, orders: orders);
    expect(find.text('قيد المراجعة'), findsOneWidget);

    // Every step the dashboard allows (adminOrder.js TRANSITIONS).
    for (final (status, label) in [
      ('paid_confirmed', 'تم تأكيد الطلب'),
      ('processing', 'قيد التجهيز'),
      ('shipped', 'تم الشحن'),
      ('in_transit', 'الطلب في الطريق'),
    ]) {
      orders.records[0] = orderJson(status: status);
      await _pullToRefresh(tester);
      expect(find.text(label), findsOneWidget, reason: status);
      expect(find.text('ORD-TEST000015'), findsOneWidget, reason: status);
    }

    // Delivered: the card goes away.
    orders.records[0] = orderJson(status: 'delivered');
    await _pullToRefresh(tester);
    expect(_cards, findsNothing);
  });

  testWidgets('cancelled from the dashboard: the card goes away', (
    tester,
  ) async {
    final orders = FakeOrdersRemote([orderJson(status: 'processing')]);
    await pumpApp(tester, _session, orders: orders);
    expect(_cards, findsOneWidget);

    orders.records[0] = orderJson(status: 'cancelled');
    await _pullToRefresh(tester);
    expect(_cards, findsNothing);
  });

  testWidgets('English', (tester) async {
    await pumpApp(
      tester,
      _english,
      orders: FakeOrdersRemote([orderJson(status: 'processing')]),
    );

    expect(find.text('Dr Jabal'), findsOneWidget);
    expect(find.text('Order number'), findsOneWidget);
    expect(find.text('ORD-TEST000015'), findsOneWidget);
  });
}
