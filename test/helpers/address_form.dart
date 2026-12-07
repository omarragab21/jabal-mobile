import 'package:dr_jabel/features/auth/presentation/widgets/phone_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The text field inside the address form's field [key]
/// (`address-name`, `address-details`, `address-notes`).
Finder addressField(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(TextField),
);

Finder addressPhoneField() => find.descendant(
  of: find.byType(PhoneField),
  matching: find.byType(TextField),
);

String? addressFieldText(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller?.text;

/// Opens the city (or area) picker [pickerKey] and taps [label] in it.
Future<void> pickPlace(
  WidgetTester tester,
  String pickerKey,
  String label,
) async {
  final picker = find.byKey(ValueKey(pickerKey));
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  await tester.tap(picker);
  await tester.pumpAndSettle();
  final option = find.text(label).last;
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// Fills the website's address form; a null value is left as it is.
Future<void> fillAddressForm(
  WidgetTester tester, {
  String? name,
  String? phone,
  String? city,
  String? area,
  String? details,
  String? notes,
}) async {
  if (name != null) await _type(tester, addressField('address-name'), name);
  if (phone != null) await _type(tester, addressPhoneField(), phone);
  if (city != null) await pickPlace(tester, 'address-city', city);
  if (area != null) await pickPlace(tester, 'address-area', area);
  if (details != null) {
    await _type(tester, addressField('address-details'), details);
  }
  if (notes != null) await _type(tester, addressField('address-notes'), notes);
}

/// Taps the form's bottom button.
Future<void> saveAddressForm(WidgetTester tester, String saveLabel) async {
  await tester.tap(find.widgetWithText(FilledButton, saveLabel));
  await tester.pumpAndSettle();
}
