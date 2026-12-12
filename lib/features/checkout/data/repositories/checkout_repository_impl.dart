import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/checkout_entities.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../datasources/checkout_remote_data_source.dart';

class CheckoutRepositoryImpl implements CheckoutRepository {
  const CheckoutRepositoryImpl(this._remote);

  final CheckoutRemoteDataSource _remote;

  @override
  Future<Result<CheckoutOptions>> getOptions() => guard(_remote.fetchOptions);

  @override
  Future<Result<PromoDiscount>> validatePromo(
    String code,
    double subtotal,
    List<OrderLineRequest> lines,
  ) => _promoGuard(() => _remote.validatePromo(code, subtotal, lines));

  @override
  Future<Result<OfferQuote>> quote(
    List<OrderLineRequest> lines, {
    String? couponCode,
  }) => _promoGuard(() => _remote.quote(lines, couponCode: couponCode));

  /// A refused code becomes a failure carrying the server's reason.
  Future<Result<T>> _promoGuard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on PromoRefusedException catch (e) {
      return Err(InvalidPromoCodeFailure(e.reason));
    } on AppException catch (e) {
      return Err(Failure.fromException(e));
    } on Object {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<PlacedOrder>> placeOrder(PlaceOrderRequest request) =>
      guard(() => _remote.placeOrder(request));
}
