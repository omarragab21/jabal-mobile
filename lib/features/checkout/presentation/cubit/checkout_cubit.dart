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
    this.quote,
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

  /// Null until the server has priced the offers (or when it cannot).
  final OfferQuote? quote;
  final OrderPhase phase;
  final PlacedOrder? placedOrder;

  /// Why the code check or the order failed.
  final Failure? failure;

  CheckoutPricing get pricing => PricingCalculator.calculate(
    cart: cart,
    options: options ?? const CheckoutOptions(deliveryFee: 0),
    promo: promo,
    quote: quote,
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
    OfferQuote? quote,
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
    quote: quote ?? this.quote,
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
    quote,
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
    required QuoteOffers quoteOffers,
    required ClearCart clearCart,
    required Address? Function(String id) findAddress,
    this.onOrderCreated,
    DeliveryLocation? address,
  }) : _getCurrentCart = getCurrentCart,
       _getOptions = getOptions,
       _applyPromoCode = applyPromoCode,
       _placeOrder = placeOrder,
       _quoteOffers = quoteOffers,
       _clearCart = clearCart,
       _findAddress = findAddress,
       super(CheckoutState(address: address));

  final GetCurrentCart _getCurrentCart;
  final GetCheckoutOptions _getOptions;
  final ApplyPromoCode _applyPromoCode;
  final PlaceOrder _placeOrder;
  final QuoteOffers _quoteOffers;
  final ClearCart _clearCart;
  final Address? Function(String id) _findAddress;
  final void Function(PlacedOrder order)? onOrderCreated;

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
    if (!cart.isEmpty) await _quote(cart);
  }

  List<OrderLineRequest> _lines(Cart cart) => [
    for (final item in cart.items)
      OrderLineRequest(productId: item.product.id, quantity: item.quantity),
  ];

  /// Offers never block checkout: without an answer the prices stay as shown.
  /// An applied code is priced with them, and taken off if now refused.
  Future<void> _quote(Cart cart) async {
    final applied = state.promo;
    final result = await _quoteOffers(_lines(cart), couponCode: applied?.code);
    // The code was changed meanwhile: this answer is about the old one.
    if (isClosed || state.promo != applied) return;
    await result.when(
      success: (quote) async => emit(
        state.copyWith(
          quote: quote,
          promo: applied == null
              ? null
              : () => PromoDiscount(
                  code: applied.code,
                  amount: quote.couponDiscount ?? applied.amount,
                  quote: quote,
                ),
        ),
      ),
      failure: (failure) async {
        if (applied == null || failure is! InvalidPromoCodeFailure) return;
        emit(
          state.copyWith(
            promoStatus: PromoStatus.invalid,
            promo: () => null,
            failure: failure,
          ),
        );
        await _quote(cart);
      },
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
    final result = await _applyPromoCode(
      code,
      state.cart.subtotal,
      _lines(state.cart),
    );
    // An answer about a code that was edited meanwhile is stale.
    if (isClosed || state.promoText.trim() != code) return;
    result.when(
      success: (promo) => emit(
        state.copyWith(
          promoStatus: PromoStatus.applied,
          promo: () => promo,
          quote: promo.quote,
        ),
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

  /// The place as one text. A saved address reads like the website's order
  /// ("شارع ..., عمّان، عبدون") followed by who receives it, which the mobile
  /// order has no other field for.
  String _shippingAddress(DeliveryLocation location, Address? saved) {
    if (saved == null) {
      return [
        location.details,
        location.label,
      ].where((p) => p.isNotEmpty).toSet().join(' - ');
    }
    final place = [
      saved.details,
      saved.cityLine,
    ].where((p) => p.isNotEmpty).join(', ');
    return [
      place,
      saved.name,
      saved.phone,
    ].where((p) => p.isNotEmpty).join(' - ');
  }

  Future<void> confirm() async {
    final address = state.address;
    if (!state.canConfirm || address == null) return;
    final id = address.addressId;
    final saved = id == null ? null : _findAddress(id);
    final notes = saved?.notes.trim() ?? '';
    emit(state.copyWith(phase: OrderPhase.submitting));
    final result = await _placeOrder(
      PlaceOrderRequest(
        lines: [
          for (final item in state.cart.items)
            OrderLineRequest(
              productId: item.product.id,
              quantity: item.quantity,
              note: item.note.isEmpty ? null : item.note,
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
        onOrderCreated?.call(placed);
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
