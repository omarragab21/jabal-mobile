import '../../domain/entities/checkout_entities.dart';

/// Where checkout talks to the server. Calls throw an `AppException`.
abstract interface class CheckoutRemoteDataSource {
  Future<CheckoutOptions> fetchOptions();

  /// Throws a `ServerException` with [CheckoutErrorCodes.invalidPromo] when
  /// the code cannot be used.
  Future<PromoDiscount> validatePromo(String code, double subtotal);

  Future<PlacedOrder> placeOrder(PlaceOrderRequest request);
}

/// Error codes of this data source.
abstract final class CheckoutErrorCodes {
  static const String invalidPromo = 'invalid_promo_code';
}
