import 'package:flutter/material.dart';

import '../appearance/appearance_controller.dart';

import '../../features/auth/auth_module.dart';
import '../../features/home/domain/entities/product.dart';
import '../../features/home/presentation/pages/category_args.dart';
import '../../features/main/main_module.dart';
import '../../features/notifications/notifications_module.dart';
import '../../features/onboarding/onboarding_module.dart';
import '../../features/orders/presentation/order_details_args.dart';
import '../../features/product_details/presentation/product_details_args.dart';
import '../../features/product_details/product_details_module.dart';
import 'app_routes.dart';

class AppRouter {
  AppRouter({
    required this.onboarding,
    required this.auth,
    required this.main,
    required this.productDetails,
    required this.notifications,
    required this.appearance,
  });

  final OnboardingModule onboarding;
  final AuthModule auth;
  final MainModule main;
  final ProductDetailsModule productDetails;
  final NotificationsModule notifications;

  /// The dashboard's mobile settings (splash, loader, currency).
  final AppearanceController appearance;

  /// For what happens outside any page (the session ending, a failed
  /// favourite).
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static void _openProduct(BuildContext context, Product product) =>
      Navigator.pushNamed(
        context,
        AppRoutes.product,
        arguments: ProductDetailsArgs(productId: product.id),
      );

  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final page = switch (settings.name) {
      AppRoutes.onboarding => onboarding.onboardingPage(),
      AppRoutes.gate => auth.gatePage(),
      AppRoutes.login => auth.loginPage(),
      AppRoutes.register => auth.registerPage(),
      AppRoutes.main => main.page(),
      AppRoutes.category => main.home.categoryPage(
        settings.arguments as CategoryArgs,
        onOpenCart: main.openCartTab,
        onOpenProduct: _openProduct,
      ),
      AppRoutes.brands => main.home.brandsPage(
        onOpenCart: main.openCartTab,
        onOpenBrand: (context, brand) => Navigator.pushNamed(
          context,
          AppRoutes.brand,
          arguments: BrandArgs(brand.id),
        ),
      ),
      AppRoutes.brand => main.home.brandPage(
        settings.arguments as BrandArgs,
        onOpenCart: main.openCartTab,
        onOpenProduct: _openProduct,
      ),
      AppRoutes.favorites => main.home.favoritesPage(
        onOpenCart: main.openCartTab,
        onOpenProduct: _openProduct,
      ),
      AppRoutes.product => productDetails.page(
        settings.arguments as ProductDetailsArgs,
        onOpenCart: main.openCartTab,
        onOpenCategory: (context, categoryId) => Navigator.pushNamed(
          context,
          AppRoutes.category,
          arguments: CategoryArgs(categoryId),
        ),
      ),
      AppRoutes.orderDetails => main.orders.detailsPage(
        (settings.arguments as OrderDetailsArgs).orderId,
      ),
      _ => onboarding.splashPage(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
