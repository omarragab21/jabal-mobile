import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_orders.dart';
import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};

Future<void> _openOrdersTab(
  WidgetTester tester,
  FakeOrdersRemote orders,
) async {
  await pumpApp(tester, _session, orders: orders);
  await tester.tap(find.text('طلباتي'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the server orders are split into current and previous', (
    tester,
  ) async {
    await _openOrdersTab(
      tester,
      FakeOrdersRemote([
        orderJson(),
        orderJson(id: 16, number: 'ORD-DONE', status: 'delivered'),
      ]),
    );

    expect(find.text('ORD-TEST000015'), findsOneWidget);
    expect(find.text('قيد المراجعة'), findsOneWidget);
    expect(find.text('ORD-DONE'), findsNothing);

    await tester.tap(find.text('الطلبات السابقة'));
    await tester.pumpAndSettle();
    expect(find.text('ORD-DONE'), findsOneWidget);
    expect(find.text('ORD-TEST000015'), findsNothing);
  });

  testWidgets('details show the server data; no cancel or invoice', (
    tester,
  ) async {
    await _openOrdersTab(tester, FakeOrdersRemote([orderJson()]));
    await tester.tap(find.text('ORD-TEST000015'));
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل الطلب'), findsOneWidget);
    expect(find.text('تتبع الطلب'), findsOneWidget);
    expect(find.text('لم تبدأ بعد'), findsNWidgets(5));
    expect(find.text('جبل فيتامين سي'), findsOneWidget);
    expect(find.text('إلغاء الطلب'), findsNothing);
    expect(find.text('عرض الفاتورة'), findsNothing);
  });

  testWidgets('no connection: a retry, never made-up orders', (tester) async {
    final orders = FakeOrdersRemote([orderJson()])
      ..failure = const NetworkException();
    await _openOrdersTab(tester, orders);
    expect(find.text('ORD-TEST000015'), findsNothing);

    orders.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('ORD-TEST000015'), findsOneWidget);
  });
}
