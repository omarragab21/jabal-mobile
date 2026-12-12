import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/features/auth/presentation/login/login_page.dart';
import 'package:dr_jabel/features/main/presentation/widgets/app_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../helpers/test_app.dart';

const _seen = {StorageKeys.onboardingSeen: true};
const _session = {..._seen, ...signedInPrefs};

Future<void> _type(WidgetTester t, int index, String text) async {
  await t.enterText(find.byType(TextField).at(index), text);
  await t.pump();
}

Future<void> _signIn(WidgetTester tester, String password) async {
  await _type(tester, 0, fakeEmail);
  await _type(tester, 1, password);
  await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
  await settle(tester);
}

Future<void> _openRegister(WidgetTester tester) async {
  await tester.tapOnText(
    find.textRange.ofSubstring('إنشاء حساب', skipOffstage: false),
  );
  await tester.pumpAndSettle();
}

Future<void> _register(WidgetTester tester, String email) async {
  await _type(tester, 0, 'سارة أحمد');
  await _type(tester, 1, email);
  await _type(tester, 2, '0771234567');
  await _type(tester, 3, 'Str0ng!Pass#9');
  await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
  await settle(tester);
}

Future<String?> _token() async =>
    (await SharedPreferences.getInstance()).getString(StorageKeys.authToken);

void main() {
  const google = ValueKey('login-google');
  const apple = ValueKey('login-apple');

  testWidgets(
    'Android offers Google only',
    (tester) async {
      await pumpApp(tester, _seen);
      expect(find.byKey(google), findsOneWidget);
      expect(find.byKey(apple), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'iOS offers Google and Apple',
    (tester) async {
      await pumpApp(tester, _seen);
      expect(find.byKey(google), findsOneWidget);
      expect(find.byKey(apple), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('empty login shows field errors, nothing is sent', (
    tester,
  ) async {
    await pumpApp(tester, _seen);
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(find.text('البريد الإلكتروني مطلوب'), findsOneWidget);
    expect(find.text('كلمة المرور مطلوبة'), findsOneWidget);
    expect(await _token(), isNull);
  });

  testWidgets('wrong password -> message; right one -> token saved, home', (
    tester,
  ) async {
    await pumpApp(tester, _seen);
    await _signIn(tester, 'wrongpass');
    expect(
      find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة'),
      findsOneWidget,
    );
    expect(await _token(), isNull);

    await _signIn(tester, fakePassword);
    expect(find.byType(AppBottomNavBar), findsOneWidget);
    expect(await _token(), fakeToken);
  });

  testWidgets('no connection says so and saves nothing', (tester) async {
    final account = FakeAccount()..failure = const NetworkException();
    await pumpApp(tester, _seen, account: account);
    await _signIn(tester, fakePassword);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(await _token(), isNull);
  });

  testWidgets('saved token goes straight in', (tester) async {
    await pumpApp(tester, _session);
    expect(find.byType(AppBottomNavBar), findsOneWidget);
  });

  testWidgets('saved token the server refuses -> login, token removed', (
    tester,
  ) async {
    final account = FakeAccount()..failure = const UnauthorizedException();
    await pumpApp(tester, _session, account: account);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(await _token(), isNull);
    expect(find.text('انتهت جلستك، سجّل الدخول من جديد'), findsOneWidget);
  });

  testWidgets('offline start keeps the customer signed in', (tester) async {
    final account = FakeAccount()..failure = const NetworkException();
    await pumpApp(tester, _session, account: account);
    expect(find.byType(AppBottomNavBar), findsOneWidget);
    expect(await _token(), fakeToken);
  });

  testWidgets('register: validation, then straight home with a token', (
    tester,
  ) async {
    await pumpApp(tester, _seen);
    await _openRegister(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.text('الاسم مطلوب'), findsOneWidget);

    await _register(tester, 'new@example.com');
    expect(find.byType(AppBottomNavBar), findsOneWidget);
    expect(await _token(), fakeToken);
  });

  testWidgets('register with a used e-mail says so', (tester) async {
    await pumpApp(tester, _seen);
    await _openRegister(tester);
    await _register(tester, fakeEmail);
    expect(find.text('البريد الإلكتروني مسجّل بالفعل'), findsOneWidget);
    expect(await _token(), isNull);
  });

  testWidgets('country picker on register: pinned order, selection', (
    tester,
  ) async {
    await pumpApp(tester, _seen);
    await _openRegister(tester);
    await tester.tap(find.text('+962'));
    await tester.pumpAndSettle();
    final jo = tester.getTopLeft(find.text('الأردن').last).dy;
    final sa = tester.getTopLeft(find.text('السعودية')).dy;
    final eg = tester.getTopLeft(find.text('مصر')).dy;
    expect(jo < sa && sa < eg, isTrue);
    await tester.tap(
      find.descendant(of: find.byType(ListTile), matching: find.text('مصر')),
    );
    await tester.pumpAndSettle();
    expect(find.text('+20'), findsOneWidget);
  });

  testWidgets('English login is left to right, without a back arrow', (
    tester,
  ) async {
    await pumpApp(tester, {..._seen, StorageKeys.languageCode: 'en'});
    expect(directionOf(tester), TextDirection.ltr);
    expect(find.text('Forgot password?'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppPageHeader),
        matching: find.byType(InkResponse),
      ),
      findsNothing,
    );
  });

  testWidgets('the e-mail and password are never autocorrected', (
    tester,
  ) async {
    await pumpApp(tester, _seen);
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields, hasLength(2));
    expect(fields.map((f) => f.autocorrect), everyElement(isFalse));
    expect(fields.map((f) => f.enableSuggestions), everyElement(isFalse));
  });

  testWidgets('a blocked account gets the "cannot be used" dialog', (
    tester,
  ) async {
    final account = FakeAccount()
      ..failure = const ServerException('blocked', statusCode: 403);
    await pumpApp(tester, _seen, account: account);
    await _signIn(tester, fakePassword);
    expect(find.text('لا يمكن إكمال تسجيل الدخول'), findsOneWidget);
    expect(find.text('تواصل مع الدعم'), findsOneWidget);
    expect(await _token(), isNull);
  });
}
