/// What the app may show differently from the website (Mobile settings >
/// Product details, Visual identity, Homepage). Everything else is written
/// once, under General settings, for both.
const _appOwn = {
  'primary_color',
  'logo',
  'product_tabs',
  'home_section_offers_title_ar',
  'home_section_offers_title_en',
};

/// The settings as the app reads them: the app's own value (`mobile_<key>`)
/// laid over the website's `<key>` for the keys above; an empty one keeps the
/// website's. The `mobile_` keys stay in the map.
Map<String, dynamic> mobileFirst(Map<String, dynamic> settings) {
  final merged = {...settings};
  for (final key in _appOwn) {
    final value = settings['mobile_$key'];
    if (value == null || (value is String && value.trim().isEmpty)) continue;
    merged[key] = value;
  }
  return merged;
}
