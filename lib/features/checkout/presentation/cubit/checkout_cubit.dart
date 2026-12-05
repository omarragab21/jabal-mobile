import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../address/domain/entities/address.dart';
import '../../../address/domain/entities/delivery_location.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/usecases/cart_use_cases.dart';
import '../../domain/entities/checkout_entities.dart';
import '../../domain/services/pricing_calculator.dart';
import '../../domain/usecases/checkout_use_cases.dart';

enum CheckoutStatus { loading, ready, failed }

/// The state of the discount code field.
enum PromoStatus {
  idle,
  applying,
  applied,
  invalid,

  /// The code could not be checked (no connection, server trouble).
  failed,
}

/// Where placing the order is.
enum OrderPhase { idle, submitting, placed, failed }

class CheckoutState extends Equatable {
  const CheckoutState({
    this.status = CheckoutStatus.loading,
    this.cart = const Cart.empty(),
    this.options,
    this.address,
    this.promoText = '',
    this.promoStatus = PromoStatus.idle,
    this.promo,
    this.phase = OrderPhase.idle,
    this.placedOrder,
    this.failure,
  });

  final CheckoutStatus status;
  final Cart cart;
  final CheckoutOptions? options;

  /// Where the order goes; null until the customer chooses.
  final DeliveryLocation? address;
  final String promoText;
  final PromoStatus promoStatus;
  final PromoDiscount? promo;
  final OrderPhase phase;
  final PlacedOrder? placedOrder;

  /// Why the code check or the order failed.
  final Failure? failure;

  CheckoutPricing get pricing => PricingCalculator.calculate(
    cart: cart,
    options: options ?? const CheckoutOptions(deliveryFee: 0),
    promo: promo,
  );

  bool get canApplyPromo =>
      promoText.trim().isNotEmpty &&
      promoStatus != PromoStatus.applying &&
      !(promoStatus == PromoStatus.applied && promo?.code == promoText.trim());

  bool get canConfirm =>
      status == CheckoutStatus.ready &&
      !cart.isEmpty &&
      address != null &&
      promoStatus != PromoStatus.applying &&
      phase == OrderPhase.idle;

  CheckoutState copyWith({
    CheckoutStatus? status,
    Cart? cart,
    CheckoutOptions? options,
    DeliveryLocation? Function()? address,
    String? promoText,
    PromoStatus? promoStatus,
    PromoDiscount? Function()? promo,
    OrderPhase? phase,
    PlacedOrder? placedOrder,
    Failure? failure,
  }) => CheckoutState(
    status: status ?? this.status,
    cart: cart ?? this.cart,
    options: options ?? this.options,
    address: address != null ? address() : this.address,
    promoText: promoText ?? this.promoText,
    promoStatus: promoStatus ?? this.promoStatus,
    promo: promo != null ? promo() : this.promo,
    phase: phase ?? this.phase,
    placedOrder: placedOrder ?? this.placedOrder,
    failure: failure ?? this.failure,
  );

  @override
  List<Object?> get props => [
    status,
    cart,
    options,
    address,
    promoText,
    promoStatus,
    promo,
    phase,
    placedOrder,
    failure,
  ];
}

/// View model of the checkout page: loads the cart and the store's delivery
/// rules, keeps the customer's choices and places the order.
class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit({
    required GetCurrentCart getCurrentCart,
    required GetCheckoutOptions getOptions,
    required ApplyPromoCode applyPromoCode,
    required PlaceOrder placeOrder,
    required ClearCart clearCart,
    required Address? Function(String id) findAddress,
    DeliveryLocation? address,
  }) : _getCurrentCart = getCurrentCart,
       _getOptions = getOptions,
       _applyPromoCode = applyPromoCode,
       _placeOrder = placeOrder,
       _clearCart = clearCart,
       _findAddress = findAddress,
       super(CheckoutState(address: address));

  final GetCurrentCart _getCurrentCart;
  final GetCheckoutOptions _getOptions;
  final ApplyPromoCode _applyPromoCode;
  final PlaceOrder _placeOrder;
  final ClearCart _clearCart;
  final Address? Function(String id) _findAddress;

  Future<void> load(String languageCode) async {
    emit(state.copyWith(status: CheckoutStatus.loading));
    final (cartResult, optionsResult) = await (
      _getCurrentCart(languageCode),
      _getOptions(),
    ).wait;
    if (isClosed) return;
    final cart = cartResult.when(success: (v) => v, failure: (_) => null);
    final options = optionsResult.when(success: (v) => v, failure: (_) => null);
    if (cart == null || options == null) {
      emit(state.copyWith(status: CheckoutStatus.failed));
      return;
    }
    emit(
      state.copyWith(
        status: CheckoutStatus.ready,
        cart: cart,
        options: options,
      ),
    );
  }

  void setAddress(DeliveryLocation? address) {
    if (address != state.address) emit(state.copyWith(address: () => address));
  }

  void promoChanged(String text) {
    // Editing an applied code takes its discount off until applied again.
    final changed = text.trim() != state.promo?.code;
    emit(
      state.copyWith(
        promoText: text,
        promoStatus: PromoStatus.idle,
        promo: changed ? () => null : null,
      ),
    );
  }

  Future<void> applyPromo() async {
    if (!state.canApplyPromo) return;
    final code = state.promoText.trim();
    emit(state.copyWith(promoStatus: PromoStatus.applying));
    final result = await _applyPromoCode(code, state.cart.subtotal);
    // An answer about a code that was edited meanwhile is stale.
    if (isClosed || state.promoText.trim() != code) return;
    result.when(
      success: (promo) => emit(
        state.copyWith(promoStatus: PromoStatus.applied, promo: () => promo),
      ),
      failure: (failure) => emit(
        state.copyWith(
          promoStatus: failure is InvalidPromoCodeFailure
              ? PromoStatus.invalid
              : PromoStatus.failed,
          promo: () => null,
          failure: failure,
        ),
      ),
    );
  }

  /// The place as one text: the address, its area, and who receives it.
  String _shippingAddress(DeliveryLocation location, Address? saved) {
    final parts = <String>[location.details];
    for (final extra in [saved?.area ?? '', saved?.city ?? '']) {
      if (extra.isNotEmpty && !parts.any((p) => p.contains(extra))) {
        parts.add(extra);
      }
    }
    parts.add(location.label);
    final phone = saved?.phone ?? '';
    if (phone.isNotEmpty) parts.add(phone);
    return parts.where((p) => p.isNotEmpty).toSet().join(' - ');
  }

  Future<void> confirm() async {
    final address = state.address;
    if (!state.canConfirm || address == null) return;
    final id = address.addressId;
    final saved = id == null ? null : _findAddress(id);
    final notes = saved?.instructions.trim() ?? '';
    emit(state.copyWith(phase: OrderPhase.submitting));
    final result = await _placeOrder(
      PlaceOrderRequest(
        lines: [
          for (final item in state.cart.items)
            OrderLineRequest(
              productId: item.product.id,
              quantity: item.quantity,
            ),
        ],
        shippingAddress: _shippingAddress(address, saved),
        shippingCost: state.pricing.deliveryFee,
        promoCode: state.promo?.code,
        notes: notes.isEmpty ? null : notes,
      ),
    );
    await result.when(
      success: (placed) async {
        // The order exists even if the page is gone: the cart must empty.
        await _clearCart();
        if (isClosed) return;
        emit(state.copyWith(phase: OrderPhase.placed, placedOrder: placed));
      },
      failure: (failure) async {
        if (isClosed) return;
        emit(state.copyWith(phase: OrderPhase.failed, failure: failure));
      },
    );
  }

  /// The failure was shown; the customer may try again.
  void acknowledgeFailure() {
    if (state.phase == OrderPhase.failed) {
      emit(state.copyWith(phase: OrderPhase.idle));
    }
  }
}
