import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';

/// Delivery 2.00; `Jabal2026` takes 10% off.
class FakeCheckoutRemote implements CheckoutRemoteDataSource {
  CheckoutOptions options = const CheckoutOptions(deliveryFee: 2);
  AppException? orderFailure;
  AppException? promoFailure;
  final List<PlaceOrderRequest> placed = [];

  @override
  Future<CheckoutOptions> fetchOptions() async => options;

  @override
  Future<PromoDiscount> validatePromo(
    String code,
    double subtotal,
    List<OrderLineRequest> lines,
  ) async {
    if (promoFailure case final error?) throw error;
    if (code.toLowerCase() != 'jabal2026') {
      throw const PromoRefusedException();
    }
    return PromoDiscount(code: code, amount: subtotal * 0.10);
  }

  /// What the server's offers answer; none by default.
  OfferQuote offers = const OfferQuote(grossSubtotal: 0, offerDiscount: 0);
  final List<List<OrderLineRequest>> quoted = [];
  final List<String?> quotedCodes = [];
  String? quoteRefusal;

  @override
  Future<OfferQuote> quote(
    List<OrderLineRequest> lines, {
    String? couponCode,
  }) async {
    quoted.add(lines);
    quotedCodes.add(couponCode);
    if (couponCode != null && quoteRefusal != null) {
      throw PromoRefusedException(quoteRefusal!);
    }
    return offers;
  }

  @override
  Future<PlacedOrder> placeOrder(PlaceOrderRequest request) async {
    if (orderFailure case final error?) throw error;
    placed.add(request);
    return const PlacedOrder(id: '15', number: 'ORD-TEST000015');
  }
}
