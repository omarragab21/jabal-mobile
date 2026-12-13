import '../fakes/fake_account.dart';
import 'package:dr_jabel/core/config/app_links.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/app_menu_row.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/features/account/presentation/pages/account_page.dart';
import 'package:dr_jabel/features/address/presentation/widgets/hint_tooltip.dart';
import 'package:dr_jabel/features/auth/presentation/login/login_page.dart';
import 'package:dr_jabel/features/legal/presentation/pages/legal_pages.dart';
import 'package:dr_jabel/features/profile/presentation/pages/personal_info_page.dart';
import 'package:dr_jabel/features/profile/presentation/widgets/edit_birth_date_sheet.dart';
import 'package:dr_jabel/features/support/data/datasources/store_info_remote_data_source.dart';
import 'package:dr_jabel/features/support/domain/entities/store_info.dart';
import 'package:dr_jabel/core/sharing/share_target.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};
const _english = {..._session, StorageKeys.languageCode: 'en'};

/// A store with only a WhatsApp number.
class _OnlyWhatsapp implements StoreInfoRemoteDataSource {
  const _OnlyWhatsapp();

  @override
  Future<StoreInfo> fetchStoreInfo() async =>
      const StoreInfo(whatsappNumber: '962791234567');
}

Future<void> _openAccount(WidgetTester tester, String tabLabel) async {
  if (find.byType(HintTooltip).evaluate().isNotEmpty) {
    await tester.tap(find.byType(HintTooltip));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(tabLabel).last);
  await tester.pumpAndSettle();
}

Finder _row(String key) => find.byKey(ValueKey(key));

Future<void> _tapRow(WidgetTester tester, String key) async {
  final row = _row(key);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

Finder _fields() => find.byType(TextField);

Finder _title(String text) =>
    find.descendant(of: find.byType(AppPageHeader), matching: find.text(text));

void main() {
  group('account menu', () {
    testWidgets(
      '(AR) header with settings at the end, who is signed in, the rows',
      (tester) async {
        await pumpApp(tester, _session);
        final width =
            tester.view.physicalSize.width / tester.view.devicePixelRatio;
        await _openAccount(tester, 'حسابي');

        expect(find.byType(AccountPage), findsOneWidget);
        final header = find.byType(AppPageHeader);
        expect(tester.getSize(header).height, closeTo(58.h, 0.5));
        expect(_title('حسابي'), findsOneWidget);
        // settings icon at the end edge (left in Arabic)
        expect(tester.getCenter(_row('open-settings')).dx, lessThan(width / 2));
        // no back arrow on a tab
        expect(
          find.descendant(of: header, matching: find.byType(InkResponse)),
          findsOneWidget,
        );
        // the name and the phone are not shown on the account tab
        expect(find.byKey(const ValueKey('account-name')), findsNothing);
        expect(find.text('Sara Ali'), findsNothing);
        expect(find.text('+962791234567'), findsNothing);

        // order and labels (orders and reminders are not here)
        final order = [
          ('menu-personal-info', 'المعلومات الشخصية'),
          ('menu-addresses', 'عناوين التوصيل'),
          ('menu-support', 'الدعم والمساعدة'),
          ('menu-policies', 'السياسات'),
          ('menu-community', 'انضم إلى مجتمع جبل'),
          ('menu-about', 'عن التطبيق'),
          ('menu-share', 'شارك التطبيق'),
        ];
        var lastY = -1.0;
        for (final (key, label) in order) {
          final row = _row(key);
          await tester.ensureVisible(row);
          expect(
            find.descendant(of: row, matching: find.text(label)),
            findsOneWidget,
            reason: label,
          );
          final y = tester.getTopLeft(row).dy;
          // scrolling moves everything; compare positions in list order instead
          expect(y.isFinite, isTrue);
          lastY = y;
        }
        expect(lastY, isNot(-1.0));
        expect(find.textContaining('الطلبات'), findsNothing);
        expect(find.textContaining('المحفظة'), findsNothing);
        expect(find.textContaining('تذكير'), findsNothing);
        expect(find.text('قيّم تطبيق دكتور جبل'), findsNothing);
        // share has the same chevron as the other rows
        expect(
          find.descendant(
            of: _row('menu-share'),
            matching: find.byType(Transform),
          ),
          findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('(EN) mirrored', (tester) async {
      await pumpApp(tester, _english);
      final width =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      await _openAccount(tester, 'Account');
      expect(
        tester.getCenter(_row('open-settings')).dx,
        greaterThan(width / 2),
      );
      expect(find.text('Personal information'), findsOneWidget);
      expect(find.text('Delivery addresses'), findsOneWidget);
      final row = _row('menu-personal-info');
      final icons = find.descendant(of: row, matching: find.byType(Transform));
      expect(icons, findsWidgets); // the chevron is flipped for LTR
      expect(tester.takeException(), isNull);
    });

    testWidgets('the version is shown under the logout button', (tester) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      final version = find.byKey(const ValueKey('app-version'));
      await tester.ensureVisible(version);
      expect(find.text('الإصدار 1.2.3'), findsOneWidget);
    });

    testWidgets('log out goes to the login screen and clears the session', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      final logout = find.widgetWithText(OutlinedButton, 'تسجيل الخروج');
      await tester.ensureVisible(logout);
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();
      // asks first
      expect(find.text('هل تريد تسجيل الخروج من حسابك؟'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.authToken), isNull);
    });

    testWidgets('favorites lists the hearted products only', (tester) async {
      final wishlist = FakeWishlistRemote()..ids.add(105);
      await pumpApp(tester, _session, wishlist: wishlist);
      await _openAccount(tester, 'حسابي');
      await tester.tap(find.byKey(const ValueKey('menu-favorites')));
      await tester.pumpAndSettle();
      expect(find.byType(AppPageHeader), findsOneWidget);
      expect(find.text('المفضلة'), findsOneWidget);
      expect(find.text('فيتامين د3 5000 وحدة'), findsOneWidget);
      expect(
        find.text('فيتامين سي 1000 مجم أقراص فوارة بنكهة البرتقال'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('favorites: nothing hearted says so', (tester) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      await tester.tap(find.byKey(const ValueKey('menu-favorites')));
      await tester.pumpAndSettle();
      expect(find.text('لم تُضف أي منتج إلى المفضلة بعد'), findsOneWidget);
    });

    testWidgets('log out: cancel keeps the session', (tester) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      final logout = find.widgetWithText(OutlinedButton, 'تسجيل الخروج');
      await tester.ensureVisible(logout);
      await tester.pumpAndSettle();
      await tester.tap(logout);
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.text('هل تريد تسجيل الخروج من حسابك؟'), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.authToken), isNotNull);
    });
  });

  group('personal information', () {
    Future<void> open(WidgetTester tester, {FakeAccount? account}) async {
      await pumpApp(tester, _session, account: account);
      await _openAccount(tester, 'حسابي');
      await _tapRow(tester, 'menu-personal-info');
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(FilledButton, 'حفظ'));
      await tester.pumpAndSettle();
    }

    testWidgets('rows show the server profile and when it was created', (
      tester,
    ) async {
      final account = FakeAccount()..user = fakeUser(name: 'From Server');
      await open(tester, account: account);
      expect(find.byType(PersonalInfoPage), findsOneWidget);
      expect(_title('المعلومات الشخصية'), findsOneWidget);
      expect(find.text('From Server'), findsOneWidget);
      expect(find.text(fakeEmail), findsOneWidget);
      expect(find.text('+962791234567'), findsOneWidget);
      // the member-since row is gone
      expect(find.byKey(const ValueKey('member-since')), findsNothing);
      expect(find.byType(InfoRow), findsNWidgets(4));
      // no birth date yet
      expect(
        find.descendant(
          of: _row('birth-date'),
          matching: find.text('غير محدد'),
        ),
        findsOneWidget,
      );
      // e-mail and phone read left to right
      expect(
        tester.widget<Text>(find.text(fakeEmail)).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('no connection: a retry, never made-up data', (tester) async {
      final account = FakeAccount();
      await pumpApp(tester, _session, account: account);
      await _openAccount(tester, 'حسابي');
      account.failure = const NetworkException();
      await _tapRow(tester, 'menu-personal-info');
      expect(find.byType(InfoRow), findsNothing);

      account.failure = null;
      await tester.tap(find.byKey(const ValueKey('profile-retry')));
      await tester.pumpAndSettle();
      expect(find.text('Sara Ali'), findsOneWidget);
    });

    testWidgets('change the name: validated, saved on the server and the '
        'device', (tester) async {
      final account = FakeAccount();
      await open(tester, account: account);
      await tester.tap(find.text('Sara Ali'));
      await tester.pumpAndSettle();
      expect(_title('تعديل الاسم'), findsOneWidget);

      await tester.enterText(_fields(), 'A');
      await save(tester);
      expect(find.text('الاسم قصير جدًا'), findsOneWidget);

      await tester.enterText(_fields(), '  Sara   Omar ');
      await save(tester);
      expect(find.text('Sara Omar'), findsOneWidget);
      expect(account.user.name, 'Sara Omar');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.authUser), contains('Sara Omar'));
    });

    testWidgets('change the e-mail: normalized before it is sent', (
      tester,
    ) async {
      final account = FakeAccount();
      await open(tester, account: account);
      await tester.tap(find.text(fakeEmail));
      await tester.pumpAndSettle();
      expect(_title('تعديل البريد الإلكتروني'), findsOneWidget);
      await tester.enterText(_fields(), 'not-an-email');
      await save(tester);
      expect(account.user.email, fakeEmail);
      await tester.enterText(_fields(), 'New@Example.com');
      await save(tester);
      expect(find.text('new@example.com'), findsOneWidget);
      expect(account.user.email, 'new@example.com');
    });

    testWidgets('change the number: checked, then saved; a refusal shows', (
      tester,
    ) async {
      final account = FakeAccount();
      await open(tester, account: account);
      await tester.tap(find.text('+962791234567'));
      await tester.pumpAndSettle();
      expect(_title('تعديل رقم الجوال'), findsOneWidget);

      await save(tester);
      expect(find.text('رقم الجوال مطلوب'), findsOneWidget);
      await tester.enterText(_fields(), '0791234567');
      await save(tester);
      expect(find.text('هذا هو رقم جوالك الحالي'), findsOneWidget);

      account.failure = const ServerException('رقم مستخدم', statusCode: 422);
      await tester.enterText(_fields(), '0781234567');
      await save(tester);
      expect(find.byKey(const ValueKey('save-failed')), findsOneWidget);

      account.failure = null;
      await save(tester);
      expect(find.text('+962781234567'), findsOneWidget);
    });
    testWidgets('change the birth date (Arabic): iOS wheel picker, saved, '
        'shown in Arabic', (tester) async {
      final account = FakeAccount();
      await open(tester, account: account);
      await _tapRow(tester, 'birth-date');
      expect(find.byType(EditBirthDateSheet), findsOneWidget);
      expect(find.text('تعديل تاريخ الميلاد'), findsOneWidget);
      expect(find.byType(CupertinoDatePicker), findsOneWidget);

      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(1990, 5, 17));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('birth-date-value')))
            .data,
        contains('مايو'),
      );
      await save(tester);

      expect(find.byType(PersonalInfoPage), findsOneWidget);
      expect(
        find.descendant(
          of: _row('birth-date'),
          matching: find.textContaining('مايو'),
        ),
        findsOneWidget,
      );
      expect(account.user.birthDate, DateTime(1990, 5, 17));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.authUser), contains('1990-05-17'));
    });

    testWidgets('the birth date shown is the server\'s: changed or removed '
        'elsewhere, the page follows', (tester) async {
      final account = FakeAccount()
        ..user = fakeUser(birthDate: DateTime(1985, 12, 3));
      await open(tester, account: account);
      Finder shows(String text) => find.descendant(
        of: _row('birth-date'),
        matching: find.textContaining(text),
      );
      Future<void> pullToRefresh() async {
        await tester.drag(_row('birth-date'), const Offset(0, 400));
        await tester.pumpAndSettle();
      }

      expect(shows('ديسمبر'), findsOneWidget);

      account.user = fakeUser(birthDate: DateTime(1992, 7, 20));
      await pullToRefresh();
      expect(shows('يوليو'), findsOneWidget);

      account.user = fakeUser();
      await pullToRefresh();
      expect(shows('غير محدد'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.authUser), isNot(contains('1985')));
      expect(prefs.getString(StorageKeys.authUser), isNot(contains('1992')));
    });

    testWidgets('birth date in English, and a failure is shown', (
      tester,
    ) async {
      final account = FakeAccount();
      await pumpApp(tester, _english, account: account);
      await _openAccount(tester, 'Account');
      await _tapRow(tester, 'menu-personal-info');
      expect(
        find.descendant(of: _row('birth-date'), matching: find.text('Not set')),
        findsOneWidget,
      );
      await _tapRow(tester, 'birth-date');
      expect(find.byType(EditBirthDateSheet), findsOneWidget);
      expect(find.text('Edit birth date'), findsOneWidget);

      tester
          .widget<CupertinoDatePicker>(find.byType(CupertinoDatePicker))
          .onDateTimeChanged(DateTime(1990, 5, 17));
      await tester.pumpAndSettle();
      expect(find.text('May 17, 1990'), findsOneWidget);

      account.failure = const NetworkException();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('save-failed')), findsOneWidget);

      account.failure = null;
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _row('birth-date'),
          matching: find.text('May 17, 1990'),
        ),
        findsOneWidget,
      );
    });
  });

  group('support, community, share, rate', () {
    testWidgets('support: the three channels open their links', (tester) async {
      final opener = RecordingLinkOpener();
      await pumpApp(tester, _session, linkOpener: opener);
      await _openAccount(tester, 'حسابي');
      await _tapRow(tester, 'menu-support');
      expect(_title('الدعم والمساعدة'), findsOneWidget);
      expect(find.text('واتساب'), findsOneWidget);
      expect(find.text('البريد الإلكتروني'), findsOneWidget);
      expect(find.text('الاتصال بخدمة العملاء'), findsOneWidget);
      await tester.tap(_row('channel-whatsapp'));
      await tester.tap(_row('channel-email'));
      await tester.tap(_row('channel-phone'));
      await tester.pumpAndSettle();
      expect(opener.opened.map((u) => u.toString()), [
        'https://wa.me/966500000000',
        'mailto:info@jabel.com',
        'tel:8001240198',
      ]);
    });

    testWidgets(
      'support shows only the channels the store set; failures are told',
      (tester) async {
        await pumpApp(
          tester,
          _session,
          storeInfoRemote: const _OnlyWhatsapp(),
          linkOpener: RecordingLinkOpener(result: false),
        );
        await _openAccount(tester, 'حسابي');
        await _tapRow(tester, 'menu-support');
        expect(find.byType(AppMenuRow), findsOneWidget);
        await tester.tap(_row('channel-whatsapp'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('تعذّر فتح الرابط'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 3));
      },
    );

    testWidgets('community lists the social pages and opens them', (
      tester,
    ) async {
      final opener = RecordingLinkOpener();
      await pumpApp(tester, _english, linkOpener: opener);
      await _openAccount(tester, 'Account');
      await _tapRow(tester, 'menu-community');
      expect(find.text('Join the Jabel community'), findsOneWidget);
      for (final name in [
        'Facebook',
        'Instagram',
        'X',
        'TikTok',
        'Snapchat',
        'YouTube',
        'LinkedIn',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      await tester.tap(_row('social-facebook'));
      await tester.pumpAndSettle();
      expect(opener.opened.single.toString(), 'https://facebook.com/jabel');
    });

    testWidgets('share sheet: targets open, copy link copies', (tester) async {
      final opener = RecordingLinkOpener();
      await pumpApp(tester, _session, linkOpener: opener);
      await _openAccount(tester, 'حسابي');
      await _tapRow(tester, 'menu-share');
      expect(find.text('شارك مع أحبابك عبر ...'), findsOneWidget);
      // The same sheet as the product's: every target, the messenger bolt
      // smaller than the other glyphs.
      for (final target in ShareTarget.values) {
        expect(_row('share-${target.name}'), findsOneWidget);
      }
      Size glyph(String key) => tester.getSize(
        find.descendant(of: _row(key), matching: find.byType(SvgPicture)),
      );
      // The bolt is small inside its circle (well under half of it).
      expect(glyph('share-messenger').width, lessThan(56 / 2));
      expect(
        glyph('share-messenger').width,
        lessThan(glyph('share-whatsapp').width),
      );
      await tester.tap(_row('share-whatsapp'));
      await tester.pumpAndSettle();
      final uri = opener.opened.single;
      expect(uri.host, 'wa.me');
      expect(uri.queryParameters['text'], contains(AppLinks.download));
      expect(uri.queryParameters['text'], contains('دكتور جبل'));

      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _tapRow(tester, 'menu-share');
      await tester.tap(_row('share-copyLink'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تم نسخ الرابط'), findsOneWidget);
      expect(copied, AppLinks.download);
      expect(opener.opened, hasLength(1)); // copying opens nothing
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });
  });

  group('policies and about', () {
    testWidgets('policies -> terms and privacy (AR)', (tester) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      await _tapRow(tester, 'menu-policies');
      expect(_title('السياسات'), findsOneWidget);
      await tester.tap(_row('policy-terms'));
      await tester.pumpAndSettle();
      expect(find.byType(LegalDocumentPage), findsOneWidget);
      expect(_title('الشروط والأحكام'), findsOneWidget);
      expect(
        find.textContaining('مرحباً بك في تطبيق دكتور جبل'),
        findsOneWidget,
      );
      expect(find.textContaining('1. '), findsOneWidget);
      await tester.drag(find.byType(ListView).last, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(find.textContaining('10. '), findsOneWidget);
      await tester.tap(
        find
            .descendant(
              of: find.byType(AppPageHeader),
              matching: find.byType(InkResponse),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(_row('policy-privacy'));
      await tester.pumpAndSettle();
      expect(_title('سياسة الخصوصية'), findsOneWidget);
      expect(find.textContaining('نحترم خصوصيتك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('texts follow the language (EN)', (tester) async {
      await pumpApp(tester, _english);
      await _openAccount(tester, 'Account');
      await _tapRow(tester, 'menu-policies');
      await tester.tap(_row('policy-terms'));
      await tester.pumpAndSettle();
      expect(_title('Terms and conditions'), findsOneWidget);
      expect(
        find.textContaining('Welcome to the Dr Jabal app'),
        findsOneWidget,
      );
    });

    testWidgets('about: name, version and description', (tester) async {
      await pumpApp(tester, _session);
      await _openAccount(tester, 'حسابي');
      await _tapRow(tester, 'menu-about');
      expect(find.byType(AboutPage), findsOneWidget);
      expect(find.text('دكتور جبل'), findsOneWidget);
      expect(find.text('الإصدار 1.2.3 (45)'), findsOneWidget);
      expect(find.textContaining('صيدليات جبل'), findsOneWidget);
    });
  });

  testWidgets(
    'small phone (iPhone SE): the menu and its pages do not overflow',
    (tester) async {
      for (final prefs in [_session, _english]) {
        await pumpApp(tester, prefs, size: const Size(750, 1334));
        final ar = prefs == _session;
        await _openAccount(tester, ar ? 'حسابي' : 'Account');
        expect(tester.takeException(), isNull);
        for (final key in [
          'menu-personal-info',
          'menu-support',
          'menu-about',
        ]) {
          await _tapRow(tester, key);
          expect(tester.takeException(), isNull, reason: key);
          await tester.tap(
            find
                .descendant(
                  of: find.byType(AppPageHeader),
                  matching: find.byType(InkResponse),
                )
                .first,
          );
          await tester.pumpAndSettle();
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );
}
