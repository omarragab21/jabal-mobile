import '../fakes/fake_account.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/app_page_header.dart';
import 'package:dr_jabel/core/widgets/app_switch.dart';
import 'package:dr_jabel/features/address/presentation/pages/address_details_page.dart';
import 'package:dr_jabel/features/address/presentation/pages/addresses_page.dart';
import 'package:dr_jabel/features/address/presentation/pages/map_picker_page.dart';
import 'package:dr_jabel/features/address/presentation/widgets/hint_tooltip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/address_form.dart';
import '../helpers/test_app.dart';

const _session = {StorageKeys.onboardingSeen: true, ...signedInPrefs};
const _english = {..._session, StorageKeys.languageCode: 'en'};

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

Finder _title(String text) =>
    find.descendant(of: find.byType(AppPageHeader), matching: find.text(text));

Future<void> _back(WidgetTester tester) async {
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

Future<void> _button(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('settings', () {
    Future<void> openSettings(WidgetTester tester, String tab) async {
      await _openAccount(tester, tab);
      await tester.tap(_row('open-settings'));
      await tester.pumpAndSettle();
    }

    testWidgets('rows, notifications switch is saved and announced', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await openSettings(tester, 'حسابي');
      expect(_title('الإعدادات'), findsOneWidget);
      expect(find.text('إعدادات الإشعارات'), findsOneWidget);
      expect(find.text('مفعّلة'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(find.text('الوضع الليلي'), findsNothing);
      expect(find.text('حذف حسابي'), findsNothing);

      await tester.tap(find.byType(Switch).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تم إيقاف الإشعارات'), findsOneWidget);
      expect(find.text('غير مفعّلة'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(StorageKeys.notificationsEnabled), isFalse);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('night mode and delete account are not offered', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await openSettings(tester, 'حسابي');
      expect(_row('setting-night-mode'), findsNothing);
      expect(_row('setting-delete'), findsNothing);
      expect(_row('setting-notifications'), findsOneWidget);
      expect(_row('setting-language'), findsOneWidget);
    });

    testWidgets(
      'language opens as a bottom sheet with a handle, not a dialog',
      (tester) async {
        await pumpApp(tester, _session);
        await openSettings(tester, 'حسابي');
        await tester.tap(_row('setting-language'));
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsOneWidget);
        expect(find.byType(Dialog), findsNothing);
        expect(find.text('لغة التطبيق المفضلة'), findsOneWidget);
      },
    );

    testWidgets(
      'language: choose English and the whole app flips to LTR, saved',
      (tester) async {
        await pumpApp(tester, _session);
        await openSettings(tester, 'حسابي');
        expect(directionOf(tester), TextDirection.rtl);
        await tester.tap(_row('setting-language'));
        await tester.pumpAndSettle();
        expect(find.text('لغة التطبيق المفضلة'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('language-en')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'تطبيق'));
        await tester.pumpAndSettle();

        expect(directionOf(tester), TextDirection.ltr);
        expect(_title('Settings'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(StorageKeys.languageCode), 'en');
      },
    );

    testWidgets('language: applying the same one changes nothing', (
      tester,
    ) async {
      await pumpApp(tester, _session);
      await openSettings(tester, 'حسابي');
      await tester.tap(_row('setting-language'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'تطبيق'));
      await tester.pumpAndSettle();
      expect(directionOf(tester), TextDirection.rtl);
      expect(_title('الإعدادات'), findsOneWidget);
    });
  });

  group('addresses', () {
    Future<void> openAddresses(WidgetTester tester, String tab) async {
      await _openAccount(tester, tab);
      await _tapRow(tester, 'menu-addresses');
    }

    /// From the list: add one through the website's form.
    Future<void> addAddress(
      WidgetTester tester, {
      required String name,
      bool makeDefault = false,
    }) async {
      await _button(tester, 'إضافة عنوان جديد');
      expect(find.byType(MapPickerPage), findsNothing);
      expect(find.byType(AddressDetailsPage), findsOneWidget);
      await fillAddressForm(
        tester,
        name: name,
        phone: '0791234567',
        city: 'عمّان',
        area: 'عبدون',
        details: 'شارع الأمير هاشم، عمارة 12',
        notes: 'يرجى الاتصال قبل الوصول',
      );
      if (makeDefault) {
        await tester.ensureVisible(
          find.byKey(const ValueKey('address-default')),
        );
        await tester.tap(find.byKey(const ValueKey('address-default')));
        await tester.pumpAndSettle();
      }
      await _button(tester, 'حفظ العنوان');
    }

    testWidgets('empty, then add through the website form', (tester) async {
      final server = FakeAddressRemote();
      await pumpApp(tester, _session, addresses: server);
      await openAddresses(tester, 'حسابي');
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(_title('عناوين التوصيل'), findsOneWidget);
      expect(find.textContaining('لا توجد عناوين محفوظة'), findsOneWidget);

      await _button(tester, 'إضافة عنوان جديد');
      expect(_title('إضافة عنوان جديد'), findsOneWidget);
      // the first address starts as the default
      expect(
        tester
            .widget<AppSwitch>(
              find.descendant(
                of: find.byKey(const ValueKey('address-default')),
                matching: find.byType(AppSwitch),
              ),
            )
            .value,
        isTrue,
      );
      await _back(tester);

      await addAddress(tester, name: 'أوس أحمد');
      // back on the list (the form is closed)
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(find.byType(AddressDetailsPage), findsNothing);
      expect(find.text('أوس أحمد'), findsOneWidget);
      expect(
        find.text('عمّان، عبدون - شارع الأمير هاشم، عمارة 12'),
        findsOneWidget,
      );
      expect(find.text('العنوان الافتراضي'), findsOneWidget);
      expect(server.records.single['notes'], 'يرجى الاتصال قبل الوصول');
      expect(server.records.single['is_default'], isTrue);
      // nothing about the address is kept on the device any more
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.addresses), isNull);
    });

    testWidgets('a second default address takes the mark and the header', (
      tester,
    ) async {
      final server = FakeAddressRemote();
      await pumpApp(tester, _session, addresses: server);
      await openAddresses(tester, 'حسابي');
      await addAddress(tester, name: 'أوس أحمد');
      await addAddress(tester, name: 'المكتب', makeDefault: true);
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(find.text('العنوان الافتراضي'), findsOneWidget);
      expect(
        server.records.where((r) => r['is_default'] == true).single['name'],
        'المكتب',
      );
      final rows = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('address-'),
      );
      expect(rows, findsNWidgets(2));
    });

    testWidgets('edit an address: prefilled, saved, and the header follows', (
      tester,
    ) async {
      final server = FakeAddressRemote();
      await pumpApp(tester, _session, addresses: server);
      await openAddresses(tester, 'حسابي');
      await addAddress(tester, name: 'أوس أحمد');

      await tester.tap(_row('address-${_firstAddressId(tester)}'));
      await tester.pumpAndSettle();
      expect(find.byType(AddressDetailsPage), findsOneWidget);
      expect(_title('تعديل العنوان'), findsOneWidget);
      expect(
        addressFieldText(tester, addressField('address-name')),
        'أوس أحمد',
      );
      expect(addressFieldText(tester, addressPhoneField()), '791234567');
      expect(find.text('عمّان'), findsOneWidget);
      expect(find.text('عبدون'), findsOneWidget);
      expect(
        addressFieldText(tester, addressField('address-details')),
        'شارع الأمير هاشم، عمارة 12',
      );
      expect(
        addressFieldText(tester, addressField('address-notes')),
        'يرجى الاتصال قبل الوصول',
      );

      // another city clears the area until one is picked
      await pickPlace(tester, 'address-city', 'إربد');
      expect(find.text('عبدون'), findsNothing);
      await _button(tester, 'حفظ العنوان');
      expect(find.text('اختر المنطقة'), findsNWidgets(2)); // hint + error
      await fillAddressForm(
        tester,
        name: 'أوس',
        area: 'الحصن',
        details: 'مجمع البواب',
        notes: '',
      );
      await _button(tester, 'حفظ العنوان');
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(find.text('أوس'), findsOneWidget);
      expect(find.text('إربد، الحصن - مجمع البواب'), findsOneWidget);
      expect(server.records.single, {
        'id': 1,
        'name': 'أوس',
        'phone_number': '+962791234567',
        'city': 'إربد، الحصن',
        'area': 'الحصن',
        'address': 'مجمع البواب',
        'notes': null,
        'is_default': true,
      });

      // the home header follows the new city
      await _back(tester);
      await tester.tap(find.text('الرئيسية').last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('التوصيل إلى إربد', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('delete asks first and clears the delivery place', (
      tester,
    ) async {
      final server = FakeAddressRemote();
      await pumpApp(tester, _session, addresses: server);
      await openAddresses(tester, 'حسابي');
      await addAddress(tester, name: 'أوس أحمد');
      await tester.tap(_row('address-${_firstAddressId(tester)}'));
      await tester.pumpAndSettle();
      await _button(tester, 'حذف العنوان');
      expect(find.text('هل أنت متأكد من حذف العنوان؟'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
      await tester.pumpAndSettle();
      expect(find.byType(AddressDetailsPage), findsOneWidget);
      expect(server.records, hasLength(1));

      await _button(tester, 'حذف العنوان');
      await tester.tap(find.widgetWithText(FilledButton, 'نعم، احذف العنوان'));
      await tester.pumpAndSettle();
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(find.text('أوس أحمد'), findsNothing);
      expect(find.textContaining('لا توجد عناوين محفوظة'), findsOneWidget);
      expect(server.records, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StorageKeys.deliverySelection), isNull);
    });

    testWidgets('English: the website labels, mirrored', (tester) async {
      await pumpApp(tester, _english);
      await _openAccount(tester, 'Account');
      await _tapRow(tester, 'menu-addresses');
      await _button(tester, 'Add a new address');
      expect(_title('Add New Address'), findsOneWidget);
      for (final label in [
        'Recipient Name',
        'Mobile number',
        'City',
        'Region',
        'Detailed address (street, building number, apartment)',
        'Delivery notes (optional)',
        'Make this address the default',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      await pickPlace(tester, 'address-city', 'Zarqa');
      expect(find.text('Zarqa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The id of the one saved address, read from the list's row key.
String _firstAddressId(WidgetTester tester) {
  final key =
      tester
              .widgetList(
                find.byWidgetPredicate(
                  (w) =>
                      w.key is ValueKey<String> &&
                      (w.key! as ValueKey<String>).value.startsWith('address-'),
                ),
              )
              .first
              .key!
          as ValueKey<String>;
  return key.value.substring('address-'.length);
}
