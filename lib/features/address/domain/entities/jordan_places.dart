/// A city or area of Jordan. The Arabic name is what the server stores (the
/// website stores the same values); the English one is only a label.
class Place {
  const Place(this.ar, this.en);

  final String ar;
  final String en;

  String label(String languageCode) => languageCode == 'ar' ? ar : en;
}

class City extends Place {
  const City(super.ar, super.en, this.areas);

  final List<Place> areas;
}

/// The cities of Jordan and the areas of each one: the same list as the
/// website's address form (website/src/data/jordanPlaces.js), so an address
/// saved on one shows the same on the other.
abstract final class JordanPlaces {
  static const List<City> cities = [
    City('عمّان', 'Amman', [
      Place('وسط البلد', 'Downtown'),
      Place('جبل عمان', 'Jabal Amman'),
      Place('جبل الحسين', 'Jabal Al-Hussein'),
      Place('جبل اللويبدة', 'Jabal Al-Weibdeh'),
      Place('الشميساني', 'Shmeisani'),
      Place('عبدون', 'Abdoun'),
      Place('الصويفية', 'Sweifieh'),
      Place('الجبيهة', 'Jubaiha'),
      Place('خلدا', 'Khalda'),
      Place('تلاع العلي', "Tla' Al-Ali"),
      Place('الرابية', 'Rabieh'),
      Place('دابوق', 'Dabouq'),
      Place('أبو نصير', 'Abu Nuseir'),
      Place('الجاردنز', 'Gardens'),
      Place('الدوار الرابع', 'Fourth Circle'),
      Place('الدوار السادس', 'Sixth Circle'),
      Place('الدوار السابع', 'Seventh Circle'),
      Place('الدوار الثامن', 'Eighth Circle'),
      Place('أم أذينة', 'Um Uthaina'),
      Place('خريبة السوق', 'Khreibet Al-Souq'),
      Place('طبربور', 'Tabarbour'),
      Place('ماركا', 'Marka'),
      Place('الهاشمي الشمالي', 'Hashmi Shamali'),
      Place('الهاشمي الجنوبي', 'Hashmi Janoubi'),
      Place('النزهة', 'Nuzha'),
      Place('القويسمة', 'Quwaismeh'),
      Place('اليادودة', 'Yadoudeh'),
      Place('ناعور', 'Naour'),
      Place('صويلح', 'Sweileh'),
      Place('شفا بدران', 'Shafa Badran'),
      Place('مرج الحمام', 'Marj Al-Hamam'),
      Place('أبو علندا', 'Abu Alanda'),
      Place('سحاب', 'Sahab'),
      Place('الجندويل', 'Jandaweel'),
      Place('بدر الجديدة', 'Badr Al-Jadida'),
      Place('المقابلين', 'Muqabalain'),
      Place('أم السماق', 'Um Al-Summaq'),
      Place('ضاحية الرشيد', 'Dahiyat Al-Rasheed'),
      Place('وادي السير', 'Wadi Al-Seer'),
      Place('الجيزة', 'Jiza'),
      Place('الموقر', 'Muwaqqar'),
      Place('الأشرفية', 'Ashrafieh'),
    ]),
    City('الزرقاء', 'Zarqa', [
      Place('وسط الزرقاء', 'Zarqa Downtown'),
      Place('الزرقاء الجديدة', 'New Zarqa'),
      Place('الرصيفة', 'Russeifa'),
      Place('الهاشمية', 'Hashemiyyeh'),
      Place('ضاحية الأمير حسن', 'Dahiyat Al-Amir Hassan'),
      Place('الظليل', 'Dhulayl'),
      Place('بيرين', 'Birain'),
      Place('الأزرق', 'Azraq'),
    ]),
    City('إربد', 'Irbid', [
      Place('وسط إربد', 'Irbid Downtown'),
      Place('حي الجامعة', 'University District'),
      Place('الحصن', 'Al-Husn'),
      Place('الرمثا', 'Ramtha'),
      Place('بيت راس', 'Beit Ras'),
      Place('الطيبة', 'Taybeh'),
      Place('الوسطية', 'Wastiyyeh'),
      Place('بني كنانة', 'Bani Kenanah'),
      Place('الكورة', 'Koura'),
      Place('المزار الشمالي', 'Mazar Shamali'),
      Place('بني عبيد', 'Bani Obeid'),
      Place('الأغوار الشمالية', 'Northern Aghwar'),
      Place('أيدون', 'Aydoun'),
    ]),
    City('العقبة', 'Aqaba', [
      Place('وسط العقبة', 'Aqaba Downtown'),
      Place('الشلالة', 'Shallaleh'),
      Place('الحمامات التونسية', 'Tunisian Baths'),
      Place('القويرة', 'Quweira'),
      Place('وادي عربة', 'Wadi Araba'),
    ]),
    City('السلط', 'Salt', [
      Place('وسط السلط', 'Salt Downtown'),
      Place('الفحيص', 'Fuheis'),
      Place('ماحص', 'Mahis'),
      Place('عين الباشا', 'Ain Al-Basha'),
      Place('دير علا', 'Deir Alla'),
      Place('الشونة الجنوبية', 'Shouneh Janoubiyeh'),
      Place('عيرا ويرقا', 'Ira and Yarqa'),
    ]),
    City('مادبا', 'Madaba', [
      Place('وسط مادبا', 'Madaba Downtown'),
      Place('ذيبان', 'Dhiban'),
      Place('ماعين', "Ma'in"),
      Place('الفيصلية', 'Faisaliyeh'),
      Place('جبل نيبو', 'Mount Nebo'),
      Place('حسبان', 'Hesban'),
    ]),
    City('الكرك', 'Karak', [
      Place('وسط الكرك', 'Karak Downtown'),
      Place('مؤتة', "Mu'tah"),
      Place('المزار الجنوبي', 'Mazar Janoubi'),
      Place('القطرانة', 'Qatraneh'),
      Place('غور الصافي', 'Ghor Al-Safi'),
      Place('عي', 'Ayy'),
      Place('فقوع', "Fqu'"),
      Place('القصر', 'Qasr'),
      Place('المزرعة', "Mazra'a"),
    ]),
    City('معان', "Ma'an", [
      Place('وسط معان', "Ma'an Downtown"),
      Place('وادي موسى', 'Wadi Musa'),
      Place('الشوبك', 'Shoubak'),
      Place('الحسينية', 'Husseiniyeh'),
      Place('الجفر', 'Jafr'),
    ]),
    City('الطفيلة', 'Tafilah', [
      Place('وسط الطفيلة', 'Tafilah Downtown'),
      Place('بصيرا', 'Busaira'),
      Place('الحسا', 'Hasa'),
      Place('عفرا', 'Afra'),
    ]),
    City('جرش', 'Jerash', [
      Place('وسط جرش', 'Jerash Downtown'),
      Place('سوف', 'Souf'),
      Place('برما', 'Burma'),
      Place('ساكب', 'Sakib'),
    ]),
    City('عجلون', 'Ajloun', [
      Place('وسط عجلون', 'Ajloun Downtown'),
      Place('كفرنجة', 'Kufranjah'),
      Place('عنجرة', 'Anjara'),
      Place('عين جنا', 'Ain Janna'),
      Place('صخرة', 'Sakhra'),
    ]),
    City('المفرق', 'Mafraq', [
      Place('وسط المفرق', 'Mafraq Downtown'),
      Place('الرويشد', 'Ruwaished'),
      Place('الصفاوي', 'Safawi'),
      Place('الخالدية', 'Khalidiyah'),
      Place('أم الجمال', 'Umm Al-Jimal'),
      Place('البادية الشمالية', 'Northern Badia'),
    ]),
  ];

  static City? cityNamed(String name) =>
      cities.where((city) => city.ar == name.trim()).firstOrNull;

  /// The areas of [city]; empty for a name that is not in the list.
  static List<Place> areasOf(String city) => cityNamed(city)?.areas ?? const [];

  /// The label of a stored Arabic name; a name not in the list (an older
  /// address) is shown as it is.
  static String label(String name, String languageCode) {
    if (languageCode == 'ar') return name;
    for (final city in cities) {
      if (city.ar == name) return city.en;
      for (final area in city.areas) {
        if (area.ar == name) return area.en;
      }
    }
    return name;
  }

  /// The server's `city` value: "عمّان، عبدون" (the website stores it so).
  static String joinCityArea(String city, String area) {
    final c = city.trim();
    final a = area.trim();
    return a.isEmpty ? c : '$c، $a';
  }

  /// The reverse of [joinCityArea]: ("عمّان", "عبدون"). [area] is the
  /// server's own area field, used when the city holds no area.
  static (String, String) splitCityArea(String stored, String area) {
    final parts = stored.split('،').map((p) => p.trim()).toList();
    final city = parts.first;
    final fromCity = parts.length > 1 ? parts.sublist(1).join('، ') : '';
    return (city, fromCity.isNotEmpty ? fromCity : area.trim());
  }
}
