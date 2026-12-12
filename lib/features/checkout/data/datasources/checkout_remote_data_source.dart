import '../../../../core/error/exceptions.dart';
import '../../domain/entities/checkout_entities.dart';

/// Where checkout talks to the server. Calls throw an `AppException`.
abstract interface class CheckoutRemoteDataSource {
  Future<CheckoutOptions> fetchOptions();

  /// Throws a [PromoRefusedException] when the code cannot be used on these
  /// [lines].
  Future<PromoDiscount> validatePromo(
    String code,
    double subtotal,
    List<OrderLineRequest> lines,
  );

  /// What the running offers (and [couponCode]) take off these lines, as the
  /// server prices them. Throws a [PromoRefusedException] for a refused code.
  Future<OfferQuote> quote(List<OrderLineRequest> lines, {String? couponCode});

  Future<PlacedOrder> placeOrder(PlaceOrderRequest request);
}

/// Error codes of this data source.
abstract final class CheckoutErrorCodes {
  static const String invalidPromo = 'invalid_promo_code';
}

/// The server (or its answer) refused the discount code.
class PromoRefusedException extends ServerException {
  const PromoRefusedException([this.reason = ''])
    : super(CheckoutErrorCodes.invalidPromo, statusCode: 422);

  /// The server's own words, to tell the customer why.
  final String reason;
}
