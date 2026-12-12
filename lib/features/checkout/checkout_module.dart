import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../address/address_module.dart';
import '../address/presentation/cubit/delivery_location_cubit.dart';
import '../cart/cart_module.dart';
import '../legal/legal_module.dart';
import 'data/datasources/checkout_remote_data_source.dart';
import 'data/repositories/checkout_repository_impl.dart';
import 'domain/entities/checkout_entities.dart';
import 'domain/repositories/checkout_repository.dart';
import 'domain/usecases/checkout_use_cases.dart';
import 'presentation/cubit/checkout_cubit.dart';
import 'presentation/pages/checkout_page.dart';

/// Checkout: from "continue to checkout" in the cart to the order placed. It
/// reads the cart and the delivery address from their own modules.
class CheckoutModule {
  CheckoutModule({
    required CartModule cart,
    required AddressModule address,
    required LegalModule legal,
    required CheckoutRemoteDataSource remote,
    this.onOrderPlaced,
    this.onOrderCreated,
  }) : _cart = cart,
       _address = address,
       _legal = legal,
       _repository = CheckoutRepositoryImpl(remote);

  final CartModule _cart;
  final AddressModule _address;
  final LegalModule _legal;
  final CheckoutRepository _repository;

  /// Runs after an order is placed (the orders list is out of date).
  final VoidCallback? onOrderPlaced;

  /// Runs immediately when the server accepts the new order.
  final void Function(PlacedOrder order)? onOrderCreated;

  /// Opens checkout over the cart. [onBackHome] runs when the customer leaves
  /// the order confirmation.
  Future<void> open(
    BuildContext context, {
    required void Function(BuildContext context) onBackHome,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<DeliveryLocationCubit>.value(
            value: _address.deliveryLocation,
          ),
          BlocProvider(
            create: (_) => CheckoutCubit(
              getCurrentCart: GetCurrentCart(_cart.getCartLines, _cart.getCart),
              getOptions: GetCheckoutOptions(_repository),
              applyPromoCode: ApplyPromoCode(_repository),
              placeOrder: PlaceOrder(_repository),
              quoteOffers: QuoteOffers(_repository),
              clearCart: _cart.clearCart,
              findAddress: (id) => _address.deliveryLocation.state.addresses
                  .where((a) => a.id == id)
                  .firstOrNull,
              onOrderCreated: onOrderCreated,
              address: _address.deliveryLocation.state.selection,
            ),
          ),
        ],
        child: CheckoutPage(
          onChangeAddress: _address.openDeliverySheet,
          onOpenTerms: (ctx) => _legal.openTerms(ctx),
          onOpenPrivacy: (ctx) => _legal.openPrivacy(ctx),
          onBackHome: (ctx) {
            onOrderPlaced?.call();
            onBackHome(ctx);
          },
        ),
      ),
    ),
  );
}
