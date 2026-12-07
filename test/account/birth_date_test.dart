import 'package:dr_jabel/features/auth/data/models/auth_session_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A birth date is a calendar day: no time zone or summer time may move it.
  // Run with TZ=Asia/Amman too, where some midnights do not exist.
  test('every day since 1900 survives reading and writing unchanged', () {
    final end = DateTime.utc(2027);
    for (
      var day = DateTime.utc(1900);
      day.isBefore(end);
      day = day.add(const Duration(days: 1))
    ) {
      final text = day.toIso8601String().substring(0, 10);
      final parsed = AuthUserModel.parseDay(text);
      expect(parsed, isNotNull, reason: text);
      expect(AuthUserModel.formatDay(parsed!), text);
    }
  });

  test('what is not a day reads as no birth date', () {
    for (final value in [null, '', 'abc', '2001-02-30', '15/03/1995']) {
      expect(AuthUserModel.parseDay(value), isNull, reason: '$value');
    }
  });
}
