import 'dart:convert';

import 'package:dr_jabel/core/appearance/app_appearance.dart';
import 'package:dr_jabel/core/appearance/app_loader.dart';
import 'package:dr_jabel/core/appearance/appearance_controller.dart';
import 'package:dr_jabel/core/appearance/appearance_scope.dart';
import 'package:dr_jabel/core/appearance/splash_logo_image.dart';
import 'package:dr_jabel/core/images/app_image_cache.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/loading_overlay.dart';
import 'package:dr_jabel/core/widgets/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../helpers/test_app.dart';

/// What the dashboard saves (Mobile settings), as `/v1/mobile/settings`
/// returns it.
const _dashboard = <String, Object?>{
  'mobile_splash_bg_color': '#123456',
  'mobile_splash_text_color': '#ffee00',
  'mobile_splash_logo_bg_color': '#000000',
  'mobile_splash_logo_scale': '80',
  'mobile_splash_title_ar': 'صيدليات الجبل',
  'mobile_splash_title_en': 'Jabal Pharmacies',
  'mobile_splash_tagline_ar': 'صحتك أولاً',
  'mobile_splash_footer_en': 'Made with care',
  'mobile_splash_duration': '3.5',
  'mobile_splash_show_loader': '1',
  'mobile_loader_style': 'dots',
  'mobile_loader_color': '#FF0000',
  'mobile_loader_track_color': '#00FF00',
  'mobile_loader_size': 60,
  'mobile_loader_overlay_color': '#0000FF',
  'mobile_loader_overlay_opacity': '40',
  'mobile_loader_text_ar': 'لحظة من فضلك',
  'mobile_skeleton_base_color': '#AAAAAA',
  'mobile_skeleton_highlight_color': '#BBBBBB',
  'mobile_currency_symbol_ar': 'ر.س',
  'mobile_currency_symbol_en': 'SAR',
  'mobile_currency_position': 'before',
  // Website keys are not the app's.
  'primary_color': '#660033',
  'currency_ar': 'X',
};

Widget _scoped(AppearanceController controller, Widget child) => ScreenUtilInit(
  designSize: const Size(375, 812),
  builder: (_, _) => MaterialApp(
    home: AppearanceScope(
      controller: controller,
      child: Scaffold(body: child),
    ),
  ),
);

/// Loaders hold still in tests (flutter_test_config.dart), so the splash
/// loader can stay on.
const _inApp = {
  ..._dashboard,
  'mobile_splash_logo': 'https://cdn.example.com/icons/splash.png',
};

final _card = find.byKey(const ValueKey('product-105'));

Future<void> _scrollToText(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find
        .descendant(
          of: find.byType(RefreshIndicator),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

/// A picture cache with no network: every picture fails to load.
class _OfflineCache implements BaseCacheManager {
  final asked = <String>[];

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    asked.add(url);
    return Stream.error(const HttpExceptionWithStatus(404, 'offline'));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('reading the settings', () {
    test('nothing set: the app keeps its own look', () {
      final look = AppAppearance.fromSettings(const {});
      expect(look.splashBackground, const Color(0xFF267B00));
      expect(look.loaderShape, LoaderShape.arc);
      expect(look.loaderColor, const Color(0xFF1B851B));
      expect(look.overlayOpacity, 0.7);
      expect(look.splashDuration, const Duration(seconds: 2));
      expect(look.currencySymbol, isEmpty);
      expect(look.currencyBefore, isFalse);
    });

    test('every dashboard value is read', () {
      final look = AppAppearance.fromSettings(_dashboard);
      expect(look.splashBackground, const Color(0xFF123456));
      expect(look.splashText, const Color(0xFFFFEE00));
      expect(look.splashTitle, {
        'ar': 'صيدليات الجبل',
        'en': 'Jabal Pharmacies',
      });
      expect(look.splashTagline, {'ar': 'صحتك أولاً'});
      expect(look.splashDuration, const Duration(milliseconds: 3500));
      expect(look.splashShowLoader, isTrue);
      expect(look.loaderShape, LoaderShape.dots);
      expect(look.loaderSize, 60);
      expect(look.overlayColor, const Color(0xFF0000FF));
      expect(look.overlayOpacity, 0.4);
      expect(look.skeletonBase, const Color(0xFFAAAAAA));
      expect(look.currencySymbol, {'ar': 'ر.س', 'en': 'SAR'});
      expect(look.currencyBefore, isTrue);
    });

    test('broken values fall back one by one', () {
      final look = AppAppearance.fromSettings(const {
        'mobile_splash_bg_color': 'green',
        'mobile_loader_style': 'spiral',
        'mobile_loader_size': '500',
        'mobile_splash_duration': '0',
        'mobile_loader_overlay_opacity': 'x',
        // One language alone would leave the other price without a symbol.
        'mobile_currency_symbol_ar': 'ر.س',
      });
      expect(look.splashBackground, AppAppearance.defaults.splashBackground);
      expect(look.loaderShape, LoaderShape.arc);
      expect(look.loaderSize, 44);
      expect(look.splashDuration, const Duration(seconds: 2));
      expect(look.overlayOpacity, 0.7);
      expect(look.currencySymbol, isEmpty);
    });

    test('the splash icon: a web address and how much of the box it fills', () {
      expect(AppAppearance.defaults.splashLogoUrl, isNull);
      expect(AppAppearance.defaults.splashLogoScale, 0.6);
      final look = AppAppearance.fromSettings(const {
        'mobile_splash_logo': 'https://cdn.example.com/icons/logo.png',
        'mobile_splash_logo_scale': '80',
      });
      expect(look.splashLogoUrl, 'https://cdn.example.com/icons/logo.png');
      expect(look.splashLogoScale, 0.8);
      for (final broken in ['', 'logo.png', '/storage/logo.png', 'ftp://x/y']) {
        expect(
          AppAppearance.fromSettings({
            'mobile_splash_logo': broken,
          }).splashLogoUrl,
          isNull,
          reason: '"$broken" is not a picture the app can fetch',
        );
      }
      expect(
        AppAppearance.fromSettings(const {
          'mobile_splash_logo_scale': '10',
        }).splashLogoScale,
        0.6,
      );
    });

    test('only the keys the app reads are kept on the phone', () {
      final picked = AppAppearance.pick({
        ..._dashboard,
        'site_status': 'maintenance',
        'seo_title_ar': 'x',
        'legal_pages': <String, Object>{},
      });
      expect(
        picked.keys,
        everyElement(anyOf(startsWith('mobile_'), isIn(StoreContent.keys))),
      );
      expect(picked.containsKey('site_status'), isFalse);
      expect(picked.containsKey('seo_title_ar'), isFalse);
      expect(picked.containsKey('legal_pages'), isFalse);
    });
  });

  group('the controller', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('starts from the copy kept from the last launch', () async {
      SharedPreferences.setMockInitialValues({
        StorageKeys.appearance: jsonEncode({'mobile_loader_style': 'bar'}),
      });
      final storage = await SharedPrefsStorage.create();
      final controller = AppearanceController(
        storage,
        fetch: () async => throw Exception('offline'),
      );
      expect(controller.value.loaderShape, LoaderShape.bar);
      await controller.refresh();
      expect(
        controller.value.loaderShape,
        LoaderShape.bar,
        reason: 'a failed request changes nothing',
      );
    });

    test('a fresh answer is shown and kept for next time', () async {
      final storage = await SharedPrefsStorage.create();
      var calls = 0;
      final controller = AppearanceController(
        storage,
        fetch: () async {
          calls++;
          return {'status': true, 'data': _dashboard};
        },
      );
      var notified = 0;
      controller.addListener(() => notified++);
      await Future.wait([controller.refresh(), controller.refresh()]);
      expect(calls, 1, reason: 'one request at a time');
      expect(notified, 1);
      expect(controller.value.loaderShape, LoaderShape.dots);
      final kept =
          jsonDecode(storage.getString(StorageKeys.appearance)!)
              as Map<String, dynamic>;
      expect(kept['mobile_currency_symbol_en'], 'SAR');
      expect(
        AppearanceController(
          storage,
          fetch: () async => null,
        ).value.splashBackground,
        const Color(0xFF123456),
      );
    });

    test('a splash icon is downloaded for the next launch', () async {
      final storage = await SharedPrefsStorage.create();
      final fetched = <String>[];
      Future<void> prefetch(String url) async => fetched.add(url);
      await AppearanceController(
        storage,
        fetch: () async => {'data': _dashboard},
        prefetchImage: prefetch,
      ).refresh();
      expect(fetched, isEmpty, reason: 'no icon set');

      final controller = AppearanceController(
        storage,
        fetch: () async => {
          'data': {'mobile_splash_logo': 'https://cdn.example.com/logo.png'},
        },
        prefetchImage: (url) async => throw Exception('offline'),
      );
      await controller.refresh();
      expect(
        controller.value.splashLogoUrl,
        'https://cdn.example.com/logo.png',
        reason: 'a failed download does not undo the settings',
      );
      await AppearanceController(
        storage,
        fetch: () async => {
          'data': {'mobile_splash_logo': 'https://cdn.example.com/logo.png'},
        },
        prefetchImage: prefetch,
      ).refresh();
      expect(fetched, ['https://cdn.example.com/logo.png']);
    });
  });

  group('widgets', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    for (final shape in LoaderShape.values) {
      testWidgets('the ${shape.key} loader draws', (tester) async {
        final storage = await SharedPrefsStorage.create();
        final controller = AppearanceController(
          storage,
          fetch: () async => null,
        );
        await tester.pumpWidget(
          _scoped(controller, Center(child: AppLoader(shape: shape))),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byKey(ValueKey('app-loader-${shape.key}')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the loading overlay follows the dashboard', (tester) async {
      final storage = await SharedPrefsStorage.create();
      final controller = AppearanceController(
        storage,
        fetch: () async => {'data': _dashboard},
      );
      await tester.pumpWidget(_scoped(controller, const LoadingOverlay()));
      expect(find.byKey(const ValueKey('app-loader-arc')), findsOneWidget);

      await tester.runAsync(controller.refresh);
      await tester.pump();
      expect(find.byKey(const ValueKey('app-loader-dots')), findsOneWidget);
      final box = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(LoadingOverlay),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(box.color, const Color(0xFF0000FF).withValues(alpha: 0.4));
      // The default MaterialApp locale is English, which has no text set.
      expect(find.text('لحظة من فضلك'), findsNothing);
    });

    testWidgets('the skeleton takes the dashboard colours', (tester) async {
      final storage = await SharedPrefsStorage.create();
      final controller = AppearanceController(
        storage,
        fetch: () async => {'data': _dashboard},
      );
      await tester.runAsync(controller.refresh);
      await tester.pumpWidget(
        _scoped(controller, const Shimmer(child: ShimmerBox(width: 40))),
      );
      expect(tester.takeException(), isNull);
      expect(
        AppearanceScope.of(
          tester.element(find.byType(ShimmerBox)),
        ).skeletonBase,
        const Color(0xFFAAAAAA),
      );
    });
  });

  testWidgets('no splash loader unless the dashboard asks', (tester) async {
    await pumpApp(tester, const {}, waitSplash: false);
    expect(find.byKey(const ValueKey('splash-loader')), findsNothing);
    expect(
      find.byKey(const ValueKey('splash-logo-default')),
      findsOneWidget,
      reason: 'no icon set: the app\'s own',
    );
    expect(find.byType(SplashLogoImage), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
  });

  group('in the app', () {
    testWidgets('the splash shows the dashboard texts and colours', (
      tester,
    ) async {
      // Reading the real cache would build it (and ask for the phone's
      // folders, which tests do not have), so it is only replaced; the
      // later tests of this file just show picture placeholders.
      final cache = _OfflineCache();
      AppImageCacheManager.instance = cache;
      await pumpApp(
        tester,
        const {},
        waitSplash: false,
        mobileSettings: _inApp,
      );
      expect(find.text('صيدليات الجبل'), findsOneWidget);
      expect(find.text('صحتك أولاً'), findsOneWidget);
      // Not set in Arabic: the translation stays.
      expect(find.text('صنع في الأردن بكل حب ❤️'), findsOneWidget);
      expect(find.byKey(const ValueKey('splash-loader')), findsOneWidget);
      final logo = tester.widget<SplashLogoImage>(find.byType(SplashLogoImage));
      expect(logo.url, 'https://cdn.example.com/icons/splash.png');
      expect(find.byKey(const ValueKey('splash-logo-default')), findsNothing);
      // 80% of the 96-wide box.
      expect(
        tester.getSize(find.byType(SplashLogoImage)).width,
        moreOrLessEquals(
          96 *
              0.8 *
              tester.view.physicalSize.width /
              tester.view.devicePixelRatio /
              375,
          epsilon: 0.5,
        ),
      );
      expect(cache.asked, ['https://cdn.example.com/icons/splash.png']);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('splash-logo-fallback')),
        findsOneWidget,
        reason: 'a picture that cannot load: the app\'s own icon',
      );
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF123456));
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);
    });

    testWidgets('prices use the dashboard currency, before the number', (
      tester,
    ) async {
      await pumpApp(tester, {
        StorageKeys.onboardingSeen: true,
        ...signedInPrefs,
      }, mobileSettings: _inApp);
      await _scrollToText(tester, _card);
      expect(
        find.descendant(of: _card, matching: find.text('ر.س 8.25')),
        findsOneWidget,
      );
      expect(find.textContaining('د.أ'), findsNothing);
    });

    testWidgets('nothing set: the Jordanian dinar after the number', (
      tester,
    ) async {
      await pumpApp(tester, {
        StorageKeys.onboardingSeen: true,
        ...signedInPrefs,
      });
      await _scrollToText(tester, _card);
      expect(
        find.descendant(of: _card, matching: find.text('8.25 د.أ')),
        findsOneWidget,
      );
      expect(find.textContaining('ر.س'), findsNothing);
    });
  });
}
