import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/features/auth/presentation/login/login_page.dart';
import 'package:dr_jabel/features/home/presentation/pages/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

const _guest = {StorageKeys.onboardingSeen: true, StorageKeys.guestMode: true};

final _dialog = find.byKey(const ValueKey('login-required-dialog'));

void main() {
  testWidgets(
    'login page: "continue as guest" opens the app and is remembered',
    (tester) async {
      await pumpApp(tester, {StorageKeys.onboardingSeen: true});
      expect(find.byType(LoginPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('continue-as-guest')));
      await settle(tester);
      expect(find.byType(HomePage), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(StorageKeys.guestMode), isTrue);
    },
  );

  testWidgets('a guest who chose before lands on home at launch', (
    tester,
  ) async {
    await pumpApp(tester, _guest);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets(
    'guest: "my orders" asks to log in; login opens with a back arrow',
    (tester) async {
      await pumpApp(tester, _guest);
      await tester.tap(find.text('طلباتي'));
      await settle(tester);
      expect(_dialog, findsOneWidget);
      // still on home
      expect(find.text('طلباتي'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('guest-dialog-cancel')));
      await settle(tester);
      expect(_dialog, findsNothing);

      await tester.tap(find.text('طلباتي'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('guest-dialog-login')));
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      // opened from the app: no guest button, back returns to browsing
      expect(find.byKey(const ValueKey('continue-as-guest')), findsNothing);
      await tester.tap(
        find
            .descendant(
              of: find.byType(AppPageHeader),
              matching: find.byType(InkResponse),
            )
            .first,
      );
      await settle(tester);
      expect(find.byType(HomePage), findsOneWidget);
    },
  );

  testWidgets('guest: the cart works, checkout asks to log in', (tester) async {
    await pumpApp(tester, {
      ..._guest,
      StorageKeys.cart: '[{"id":104,"quantity":2}]',
    });
    await tester.tap(find.text('السلة'));
    await settle(tester);
    expect(find.byKey(const ValueKey('cart-item-104')), findsOneWidget);

    await tester.tap(find.text('المتابعة لإتمام الطلب'));
    await settle(tester);
    expect(_dialog, findsOneWidget);
  });

  testWidgets('guest account: rows needing an account ask to log in', (
    tester,
  ) async {
    await pumpApp(tester, _guest);
    await tester.tap(find.text('حسابي'));
    await settle(tester);
    expect(find.byKey(const ValueKey('logout')), findsNothing);
    expect(find.byKey(const ValueKey('account-login')), findsOneWidget);

    for (final row in [
      'menu-personal-info',
      'menu-addresses',
      'menu-favorites',
    ]) {
      await tester.tap(find.byKey(ValueKey(row)));
      await settle(tester);
      expect(_dialog, findsOneWidget, reason: row);
      await tester.tap(find.byKey(const ValueKey('guest-dialog-cancel')));
      await settle(tester);
    }

    // support needs no account
    await tester.tap(find.byKey(const ValueKey('menu-support')));
    await settle(tester);
    expect(_dialog, findsNothing);
  });

  testWidgets('guest dialog: register opens the register page', (tester) async {
    await pumpApp(tester, _guest);
    await tester.tap(find.text('طلباتي'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('guest-dialog-register')));
    await settle(tester);
    expect(find.text('إنشاء حساب'), findsWidgets);
    expect(find.byType(HomePage), findsNothing);
  });
}
