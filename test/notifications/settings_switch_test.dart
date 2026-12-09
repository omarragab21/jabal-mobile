import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/features/address/presentation/widgets/hint_tooltip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_notifications.dart';
import '../helpers/test_app.dart';

const Map<String, Object> _arabic = {
  StorageKeys.onboardingSeen: true,
  ...signedInPrefs,
};
const Map<String, Object> _english = {
  ..._arabic,
  StorageKeys.languageCode: 'en',
};
const Map<String, Object> _off = {
  ..._arabic,
  StorageKeys.notificationsEnabled: false,
};

Future<void> _openSettings(WidgetTester tester, String accountTab) async {
  if (find.byType(HintTooltip).evaluate().isNotEmpty) {
    await tester.tap(find.byType(HintTooltip));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(accountTab).last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-settings')));
  await tester.pumpAndSettle();
}

Future<void> _flip(WidgetTester tester) async {
  await tester.tap(find.byType(Switch).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<bool?> _saved() async => (await SharedPreferences.getInstance()).getBool(
  StorageKeys.notificationsEnabled,
);

void main() {
  group('Settings > notifications switch', () {
    testWidgets('on by default; turning it off is saved and unregisters FCM', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository();
      await pumpApp(tester, _arabic, notificationsRepository: repo);
      await _openSettings(tester, 'حسابي');
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      expect(find.text('مفعّلة'), findsOneWidget);

      await _flip(tester);

      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      expect(find.text('غير مفعّلة'), findsOneWidget);
      expect(find.text('تم إيقاف الإشعارات'), findsOneWidget);
      expect(await _saved(), isFalse);
      expect(repo.pushEnabledCalls, [false]);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('turning it back on is saved and registers FCM again', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository();
      await pumpApp(tester, _off, notificationsRepository: repo);
      await _openSettings(tester, 'حسابي');
      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
      expect(find.text('غير مفعّلة'), findsOneWidget);

      await _flip(tester);

      expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
      expect(find.text('تم تفعيل الإشعارات'), findsOneWidget);
      expect(await _saved(), isTrue);
      expect(repo.pushEnabledCalls, [true]);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('off, on, off in a row ends off and in the right order', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository();
      await pumpApp(tester, _arabic, notificationsRepository: repo);
      await _openSettings(tester, 'حسابي');

      await _flip(tester);
      await _flip(tester);
      await _flip(tester);

      expect(repo.pushEnabledCalls, [false, true, false]);
      expect(await _saved(), isFalse);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('tapping the row (not the switch) toggles it too', (
      tester,
    ) async {
      final repo = FakeNotificationsRepository();
      await pumpApp(tester, _arabic, notificationsRepository: repo);
      await _openSettings(tester, 'حسابي');

      await tester.tap(find.byKey(const ValueKey('setting-notifications')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(await _saved(), isFalse);
      expect(repo.pushEnabledCalls, [false]);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('the choice survives leaving and reopening Settings', (
      tester,
    ) async {
      await pumpApp(tester, _arabic);
      await _openSettings(tester, 'حسابي');
      await _flip(tester);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await tester.tap(
        find
            .descendant(
              of: find.byType(AppPageHeader),
              matching: find.byType(InkResponse),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('open-settings')));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch).first).value, isFalse);
    });

    testWidgets('English: labels and messages are English', (tester) async {
      final repo = FakeNotificationsRepository();
      await pumpApp(tester, _english, notificationsRepository: repo);
      await _openSettings(tester, 'Account');
      expect(find.text('Enabled'), findsOneWidget);

      await _flip(tester);

      expect(find.text('Disabled'), findsOneWidget);
      expect(find.text('Notifications turned off'), findsOneWidget);
      expect(repo.pushEnabledCalls, [false]);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });
}
