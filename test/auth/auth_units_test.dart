import 'package:dr_jabel/core/countries/countries.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('countries', () {
    test('Jordan, Saudi Arabia, Egypt come first; ISO codes are unique', () {
      expect(kCountries.take(3).map((c) => c.isoCode), ['JO', 'SA', 'EG']);
      expect(kCountries.take(3).map((c) => c.dialCodeWithPlus), [
        '+962',
        '+966',
        '+20',
      ]);
      final iso = kCountries.map((c) => c.isoCode).toSet();
      expect(iso.length, kCountries.length);
      expect(kCountries.length, greaterThan(200));
      // Only the 22 Arab League countries are offered for now.
      expect(Countries.available.length, 22);
      expect(Countries.available.take(3).map((c) => c.isoCode), [
        'JO',
        'SA',
        'EG',
      ]);
    });

    test('search by name (ar/en) and dial code', () {
      expect(Countries.search('مصر').first.isoCode, 'EG');
      expect(Countries.search('saudi').first.isoCode, 'SA');
      expect(Countries.search('+962').first.isoCode, 'JO');
      expect(Countries.search('zzzz'), isEmpty);
    });
  });
}
