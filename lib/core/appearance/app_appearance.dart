import 'package:flutter/painting.dart';

import '../utils/json_reader.dart';
import '../utils/mobile_settings.dart';
import 'store_content.dart';

export 'store_content.dart';

/// The loader shapes the dashboard offers (Mobile settings > Loading screen).
enum LoaderShape {
  arc('arc'),
  ring('ring'),
  dots('dots'),
  pulse('pulse'),
  bar('bar');

  const LoaderShape(this.key);

  /// The value saved in `mobile_loader_style`.
  final String key;

  static LoaderShape parse(Object? value) {
    final text = JsonReader.string(value).toLowerCase();
    for (final shape in values) {
      if (shape.key == text) return shape;
    }
    return arc;
  }
}

/// What the dashboard controls in the app (Mobile settings): the splash
/// screen, the loading indicator and the currency.
///
/// Each value is its own site setting (`mobile_…`), read from
/// `GET /v1/mobile/settings`. An empty or broken value keeps the app's own
/// look, so [AppAppearance.defaults] is exactly how the app looked before the
/// dashboard could change it.
class AppAppearance {
  const AppAppearance({
    this.splashBackground = const Color(0xFF267B00),
    this.splashText = const Color(0xFFFFFFFF),
    this.splashLogoBackground = const Color(0xFFFFFFFF),
    this.splashLogoUrl,
    this.splashLogoScale = 0.6,
    this.splashTitle = const {},
    this.splashTagline = const {},
    this.splashFooter = const {},
    this.splashDuration = const Duration(seconds: 2),
    this.splashShowLoader = false,
    this.loaderShape = LoaderShape.arc,
    this.loaderColor = const Color(0xFF1B851B),
    this.loaderTrack = const Color(0xFFF2F4F7),
    this.loaderSize = 44,
    this.overlayColor = const Color(0xFF161616),
    this.overlayOpacity = 0.7,
    this.loaderText = const {},
    this.skeletonBase = const Color(0xFFEAECF0),
    this.skeletonHighlight = const Color(0xFFF6F7F9),
    this.currencySymbol = const {},
    this.currencyBefore = false,
    this.store = const StoreContent(),
  });

  static const AppAppearance defaults = AppAppearance();

  // Setting keys (the same list as dashboard/src/domain/mobileSettings.js).
  static const String kSplashBg = 'mobile_splash_bg_color';
  static const String kSplashText = 'mobile_splash_text_color';
  static const String kSplashLogoBg = 'mobile_splash_logo_bg_color';
  static const String kSplashLogo = 'mobile_splash_logo';
  static const String kSplashLogoScale = 'mobile_splash_logo_scale';
  static const String kSplashTitleAr = 'mobile_splash_title_ar';
  static const String kSplashTitleEn = 'mobile_splash_title_en';
  static const String kSplashTaglineAr = 'mobile_splash_tagline_ar';
  static const String kSplashTaglineEn = 'mobile_splash_tagline_en';
  static const String kSplashFooterAr = 'mobile_splash_footer_ar';
  static const String kSplashFooterEn = 'mobile_splash_footer_en';
  static const String kSplashDuration = 'mobile_splash_duration';
  static const String kSplashShowLoader = 'mobile_splash_show_loader';
  static const String kLoaderStyle = 'mobile_loader_style';
  static const String kLoaderColor = 'mobile_loader_color';
  static const String kLoaderTrack = 'mobile_loader_track_color';
  static const String kLoaderSize = 'mobile_loader_size';
  static const String kOverlayColor = 'mobile_loader_overlay_color';
  static const String kOverlayOpacity = 'mobile_loader_overlay_opacity';
  static const String kLoaderTextAr = 'mobile_loader_text_ar';
  static const String kLoaderTextEn = 'mobile_loader_text_en';
  static const String kSkeletonBase = 'mobile_skeleton_base_color';
  static const String kSkeletonHighlight = 'mobile_skeleton_highlight_color';
  static const String kCurrencyAr = 'mobile_currency_symbol_ar';
  static const String kCurrencyEn = 'mobile_currency_symbol_en';
  static const String kCurrencyPosition = 'mobile_currency_position';

  static const List<String> keys = [
    kSplashBg,
    kSplashText,
    kSplashLogoBg,
    kSplashLogo,
    kSplashLogoScale,
    kSplashTitleAr,
    kSplashTitleEn,
    kSplashTaglineAr,
    kSplashTaglineEn,
    kSplashFooterAr,
    kSplashFooterEn,
    kSplashDuration,
    kSplashShowLoader,
    kLoaderStyle,
    kLoaderColor,
    kLoaderTrack,
    kLoaderSize,
    kOverlayColor,
    kOverlayOpacity,
    kLoaderTextAr,
    kLoaderTextEn,
    kSkeletonBase,
    kSkeletonHighlight,
    kCurrencyAr,
    kCurrencyEn,
    kCurrencyPosition,
  ];

  final Color splashBackground;
  final Color splashText;
  final Color splashLogoBackground;

  /// The picture uploaded in the dashboard for the middle of the splash (a
  /// web address); null means the app's own icon.
  final String? splashLogoUrl;

  /// How much of the white box [splashLogoUrl] fills, 0.3..1. The app's own
  /// icon keeps its design size.
  final double splashLogoScale;

  /// Texts by language code ('ar' / 'en'); a missing one means the app's
  /// own translation.
  final Map<String, String> splashTitle;
  final Map<String, String> splashTagline;
  final Map<String, String> splashFooter;
  final Duration splashDuration;
  final bool splashShowLoader;

  final LoaderShape loaderShape;
  final Color loaderColor;
  final Color loaderTrack;

  /// Logical pixels in the 375-wide design (scaled like every other size).
  final double loaderSize;
  final Color overlayColor;

  /// 0..1.
  final double overlayOpacity;
  final Map<String, String> loaderText;
  final Color skeletonBase;
  final Color skeletonHighlight;

  /// Symbol by language code; a missing one means the app's translation.
  final Map<String, String> currencySymbol;
  final bool currencyBefore;

  /// The rest of what the dashboard controls (home, product screen, About).
  final StoreContent store;

  /// Reads the `data` map of `GET /v1/mobile/settings` (or the copy kept on
  /// the phone). Keys that are not there or not valid keep the defaults.
  factory AppAppearance.fromSettings(Map<String, dynamic> raw) {
    final settings = mobileFirst(raw);
    const d = defaults;
    Map<String, String> texts(String ar, String en) => {
      'ar': ?JsonReader.stringOrNull(settings[ar]),
      'en': ?JsonReader.stringOrNull(settings[en]),
    };
    // A currency in one language only would leave the other with none: the
    // dashboard refuses that, and the app ignores it too.
    final currency = texts(kCurrencyAr, kCurrencyEn);
    return AppAppearance(
      splashBackground: parseColor(settings[kSplashBg]) ?? d.splashBackground,
      splashText: parseColor(settings[kSplashText]) ?? d.splashText,
      splashLogoBackground:
          parseColor(settings[kSplashLogoBg]) ?? d.splashLogoBackground,
      splashLogoUrl: _webAddress(settings[kSplashLogo]),
      splashLogoScale: switch (_inRange(settings[kSplashLogoScale], 30, 100)) {
        final v? => v / 100,
        null => d.splashLogoScale,
      },
      splashTitle: texts(kSplashTitleAr, kSplashTitleEn),
      splashTagline: texts(kSplashTaglineAr, kSplashTaglineEn),
      splashFooter: texts(kSplashFooterAr, kSplashFooterEn),
      splashDuration: _seconds(settings[kSplashDuration]) ?? d.splashDuration,
      splashShowLoader: JsonReader.boolean(settings[kSplashShowLoader]),
      loaderShape: LoaderShape.parse(settings[kLoaderStyle]),
      loaderColor: parseColor(settings[kLoaderColor]) ?? d.loaderColor,
      loaderTrack: parseColor(settings[kLoaderTrack]) ?? d.loaderTrack,
      loaderSize: _inRange(settings[kLoaderSize], 24, 80) ?? d.loaderSize,
      overlayColor: parseColor(settings[kOverlayColor]) ?? d.overlayColor,
      overlayOpacity: switch (_inRange(settings[kOverlayOpacity], 0, 95)) {
        final v? => v / 100,
        null => d.overlayOpacity,
      },
      loaderText: texts(kLoaderTextAr, kLoaderTextEn),
      skeletonBase: parseColor(settings[kSkeletonBase]) ?? d.skeletonBase,
      skeletonHighlight:
          parseColor(settings[kSkeletonHighlight]) ?? d.skeletonHighlight,
      currencySymbol: currency.length == 2 ? currency : const {},
      currencyBefore:
          JsonReader.string(settings[kCurrencyPosition]) == 'before',
      store: StoreContent.fromSettings(settings, parseColor: parseColor),
    );
  }

  /// `#RRGGBB` (or `RRGGBB`) to an opaque colour; anything else is null.
  static Color? parseColor(Object? value) {
    var text = JsonReader.string(value);
    if (text.startsWith('#')) text = text.substring(1);
    if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(text)) return null;
    return Color(0xFF000000 | int.parse(text, radix: 16));
  }

  static String? _webAddress(Object? value) {
    final text = JsonReader.string(value).trim();
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasAuthority) return null;
    return uri.isScheme('https') || uri.isScheme('http') ? text : null;
  }

  static double? _inRange(Object? value, double min, double max) {
    final number = JsonReader.decimalOrNull(value);
    if (number == null || number.isNaN || number < min || number > max) {
      return null;
    }
    return number;
  }

  static Duration? _seconds(Object? value) => switch (_inRange(value, 1, 8)) {
    final v? => Duration(milliseconds: (v * 1000).round()),
    null => null,
  };

  /// The text in [languageCode], else null (the caller uses its translation).
  static String? textIn(Map<String, String> texts, String languageCode) =>
      texts[languageCode];

  /// The setting keys of [settings] that belong to the app, as kept on the
  /// phone between launches.
  static Map<String, dynamic> pick(Map<String, dynamic> settings) => {
    for (final key in {
      ...keys,
      for (final key in StoreContent.keys) ...[
        key,
        if (!key.startsWith('mobile_')) 'mobile_$key',
      ],
    })
      if (settings.containsKey(key)) key: settings[key],
  };
}
