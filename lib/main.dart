import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'core/appearance/appearance_controller.dart';
import 'core/appearance/appearance_scope.dart';
import 'core/images/app_image_cache.dart';
import 'core/localization/app_localization.dart';
import 'core/localization/locale_service.dart';
import 'core/platform/link_opener.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/storage/shared_prefs_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/storage/local_storage.dart';
import 'features/account/account_module.dart';
import 'features/address/address_module.dart';
import 'features/address/data/datasources/device_location_data_source.dart';
import 'features/address/data/datasources/places_remote_data_source.dart';
import 'features/address/presentation/widgets/map_canvas.dart';
import 'features/auth/auth_module.dart';
import 'features/legal/legal_module.dart';
import 'features/profile/data/datasources/profile_remote_data_source.dart';
import 'features/profile/profile_module.dart';
import 'features/settings/settings_module.dart';
import 'features/support/data/datasources/store_info_remote_data_source.dart';
import 'features/support/support_module.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/datasources/api_auth_remote_data_source.dart';
import 'features/auth/data/datasources/social_token_data_source.dart';
import 'features/cart/cart_module.dart';
import 'features/checkout/checkout_module.dart';
import 'features/categories/categories_module.dart';
import 'features/home/data/datasources/home_remote_data_source.dart';
import 'features/home/home_module.dart';
import 'features/main/main_module.dart';
import 'features/notifications/data/datasources/firebase_messaging_data_source.dart';
import 'features/notifications/domain/repositories/notifications_repository.dart';
import 'features/notifications/notifications_module.dart';
import 'features/orders/orders_module.dart';
import 'features/orders/presentation/order_details_args.dart';
import 'features/search/search_module.dart';
import 'features/product_details/product_details_module.dart';
import 'features/onboarding/onboarding_module.dart';
import 'core/network/api_client.dart';
import 'core/network/dio_api_client.dart';
import 'core/network/network_config.dart';
import 'core/storage/storage_keys.dart';
import 'features/address/data/datasources/address_remote_data_source.dart';
import 'features/auth/presentation/auth_messages.dart';
import 'features/cart/data/datasources/api_cart_catalogue.dart';
import 'features/cart/data/repositories/stored_cart_repository.dart';
import 'features/cart/domain/repositories/cart_catalogue.dart';
import 'features/cart/domain/repositories/cart_repository.dart';
import 'features/checkout/data/datasources/api_checkout_remote_data_source.dart';
import 'features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'features/home/data/datasources/api_home_remote_data_source.dart';
import 'features/home/data/datasources/wishlist_remote_data_source.dart';
import 'features/legal/data/datasources/api_legal_data_source.dart';
import 'features/legal/data/datasources/legal_data_source.dart';
import 'features/orders/data/datasources/api_orders_remote_data_source.dart';
import 'features/orders/data/datasources/orders_remote_data_source.dart';
import 'features/product_details/data/datasources/api_product_details_remote_data_source.dart';
import 'features/product_details/data/datasources/product_details_remote_data_source.dart';
import 'features/search/data/datasources/api_search_remote_data_source.dart';
import 'features/search/data/datasources/search_remote_data_source.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  AppImageCacheManager.configureMemoryCache();
  await EasyLocalization.ensureInitialized();
  final storage = await SharedPrefsStorage.create();
  final localeService = LocaleService(storage);
  final router = buildAppRouter(storage);
  unawaited(router.notifications.initialize());
  runApp(
    AppLocalization.wrap(
      startLocale: localeService.load(),
      child: MyApp(router: router, localeService: localeService),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.router, required this.localeService});

  final AppRouter router;
  final LocaleService localeService;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: localeService,
      // Figma frame (Onboarding 01/03) is 375 x 812; every size scales from it.
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, _) => AppearanceScope(
          controller: router.appearance,
          child: MaterialApp(
            title: 'Dr Jabal',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            navigatorKey: router.navigatorKey,
            scaffoldMessengerKey: router.messengerKey,
            initialRoute: AppRoutes.splash,
            onGenerateRoute: router.onGenerateRoute,
          ),
        ),
      ),
    );
  }
}

/// Composition root: builds every feature module and the router. Everything
/// talks to the backend; the optional parameters replace a piece in tests.
AppRouter buildAppRouter(
  LocalStorage storage, {
  ApiClient? apiClient,
  AuthRemoteDataSource? authRemote,
  SocialTokenDataSource? socialTokens,
  HomeRemoteDataSource? homeRemote,
  WishlistRemoteDataSource? wishlistRemote,
  ProductDetailsRemoteDataSource? productRemote,
  SearchRemoteDataSource? searchRemote,
  CartRepository? cartRepository,
  CartCatalogue? cartCatalogue,
  CheckoutRemoteDataSource? checkoutRemote,
  OrdersRemoteDataSource? ordersRemote,
  ProfileRemoteDataSource? profileRemote,
  AddressRemoteDataSource? addressRemote,
  StoreInfoRemoteDataSource? storeInfoRemote,
  LegalDataSource? legalSource,
  LinkOpener? linkOpener,
  AppVersionReader? readVersion,
  PlacesRemoteDataSource? placesRemote,
  DeviceLocationDataSource? deviceLocation,
  MapCanvasBuilder? mapBuilder,
  NotificationsRepository? notificationsRepository,
  Future<Object?> Function()? fetchAppearance,
  bool animations = true,
}) {
  late final AuthModule auth;
  late final AppRouter router;
  late final SupportModule support;
  String languageCode() =>
      storage.getString(StorageKeys.languageCode) ??
      AppLocalization.fallback.languageCode;

  /// The server no longer accepts the token: back to the login page.
  Future<void> onSessionExpired() async {
    if (!await auth.expireSession()) return;
    router.navigatorKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.login,
      (_) => false,
    );
    _showMessage(router, (context) => 'auth.errors.session_expired'.tr());
  }

  final client =
      apiClient ??
      DioApiClient(
        // Requests carry passwords and personal data: log only while
        // developing.
        config: const NetworkConfig(enableLogging: kDebugMode),
        tokenProvider: AuthModule.tokenProvider(storage),
        onSessionExpired: onSessionExpired,
        languageCode: languageCode,
      );

  // Mobile settings from the dashboard (splash, loading indicator, currency).
  final appearance = AppearanceController(
    storage,
    fetch: fetchAppearance ?? () => client.get('/v1/mobile/settings'),
    prefetchImage: fetchAppearance == null
        ? (url) => AppImageCacheManager.instance.getSingleFile(url)
        : null,
  );

  auth = AuthModule(
    storage,
    remote: authRemote ?? ApiAuthRemoteDataSource(client),
    social: socialTokens ?? const FirebaseSocialTokenDataSource(),
    onContactSupport: (context) => support.openSupport(context),
  );
  final storedCart = cartRepository ?? StoredCartRepository(storage);
  final cart = CartModule(
    repository: storedCart,
    catalogue: cartCatalogue ?? ApiCartCatalogue(client),
  );
  final home = HomeModule(
    addToCart: cart.addToCart,
    watchCartCount: cart.watchCartCount,
    remote: homeRemote ?? ApiHomeRemoteDataSource(client),
    wishlist: wishlistRemote ?? ApiWishlistRemoteDataSource(client),
    linkOpener: linkOpener,
    animations: animations,
  );
  final search = SearchModule(
    searchProducts: home.searchProducts,
    addToCart: cart.addToCart,
    contactSupport: home.contactSupport,
    favorites: home.favorites,
    remote: searchRemote ?? ApiSearchRemoteDataSource(client),
    suggestionDebounce: animations
        ? const Duration(milliseconds: 300)
        : Duration.zero,
  );
  final address = AddressModule(
    storage,
    remote: addressRemote ?? ApiAddressRemoteDataSource(client),
    phoneValidator: auth.validation.phone,
    places: placesRemote,
    deviceLocation: deviceLocation,
    mapBuilder: mapBuilder,
    searchDebounce: animations
        ? const Duration(milliseconds: 350)
        : Duration.zero,
  );
  support = SupportModule(
    remote: storeInfoRemote ?? ApiStoreInfoRemoteDataSource(client),
    linkOpener: linkOpener,
  );
  final notifications = NotificationsModule(
    storage,
    languageCode: languageCode,
    onOpenOrderDetails: (orderId) {
      router.navigatorKey.currentState?.pushNamed(
        AppRoutes.orderDetails,
        arguments: OrderDetailsArgs(orderId: orderId),
      );
    },
    repository: notificationsRepository,
  );
  final orders = OrdersModule(
    remote:
        ordersRemote ??
        ApiOrdersRemoteDataSource(client, languageCode: languageCode),
    openSupport: support.openSupport,
    onOrdersLoaded: (list) => unawaited(notifications.syncOrderStatuses(list)),
    activeOrdersRefresh: animations ? const Duration(minutes: 1) : null,
  );
  final legal = LegalModule(
    source: legalSource ?? ApiLegalDataSource(client),
    readVersion: readVersion,
  );
  final checkout = CheckoutModule(
    cart: cart,
    address: address,
    legal: legal,
    remote: checkoutRemote ?? ApiCheckoutRemoteDataSource(client),
    onOrderPlaced: orders.refresh,
    onOrderCreated: (placed) {
      orders.refresh();
      unawaited(
        notifications.notifyOrderReceived(
          orderId: placed.id,
          orderNumber: placed.number,
        ),
      );
    },
  );
  final productDetails = ProductDetailsModule(
    addToCart: cart.addToCart,
    updateCartItem: cart.updateCartItem,
    replaceCartItem: cart.replaceCartItem,
    watchCartCount: cart.watchCartCount,
    favorites: home.favorites,
    remote: productRemote ?? ApiProductDetailsRemoteDataSource(client),
    linkOpener: linkOpener,
  );
  router = AppRouter(
    productDetails: productDetails,
    onboarding: OnboardingModule(storage, appearance: appearance),
    appearance: appearance,
    auth: auth,
    notifications: notifications,
    main: MainModule(
      home: home,
      categories: CategoriesModule(repository: home.repository),
      cart: cart,
      orders: orders,
      address: address,
      checkout: checkout,
      search: search,
      onMainReady: notifications.markNavigationReady,
      account: AccountModule(
        getCurrentSession: auth.getCurrentSession,
        logout: auth.logout,
        profile: ProfileModule(
          storage,
          validation: auth.validation,
          remote: profileRemote ?? ApiProfileRemoteDataSource(client),
        ),
        address: address,
        support: support,
        legal: legal,
        settings: SettingsModule(
          storage,
          onNotificationsChanged: notifications.setEnabled,
        ),
        openFavorites: (context) =>
            Navigator.pushNamed(context, AppRoutes.favorites),
        guard: auth.guard,
      ),
      guard: auth.guard,
    ),
  );

  // Guest browsing: what the server keeps per customer asks to log in first.
  home.favorites.canChange = () async {
    final context = router.navigatorKey.currentState?.overlay?.context;
    if (context == null) return auth.guard.isSignedIn;
    return auth.guard.require(context);
  };
  address.canPickDelivery = auth.guard.require;

  home.favorites.onFailure = (failure) => _showMessage(
    router,
    (context) => AuthMessages.failureText(context, failure),
  );

  // What belongs to the customer follows the session.
  auth.sessionChanges.listen((signedIn) {
    // Signed in or out: the next launch asks again (login, or guest).
    unawaited(auth.guard.forgetGuest());
    address.sessionChanged(signedIn);
    unawaited(() async {
      final session = (await auth.getCurrentSession()).when(
        success: (s) => s,
        failure: (_) => null,
      );
      notifications.sessionChanged(signedIn, userId: session?.user.id);
    }());
    if (signedIn) {
      unawaited(home.favorites.load());
    } else {
      home.favorites.clear();
    }
    if (storedCart is StoredCartRepository) storedCart.reload();
  });

  return router;
}

void _showMessage(AppRouter router, String Function(BuildContext) text) {
  final messenger = router.messengerKey.currentState;
  if (messenger == null) return;
  messenger.showSnackBar(SnackBar(content: Text(text(messenger.context))));
}
