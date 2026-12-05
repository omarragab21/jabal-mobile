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
  Future<PromoDiscount> validatePromo(String code, double subtotal) async {
    if (promoFailure case final error?) throw error;
    if (code.toLowerCase() != 'jabal2026') {
      throw const ServerException(
        CheckoutErrorCodes.invalidPromo,
        statusCode: 422,
      );
    }
    return PromoDiscount(code: code, amount: subtotal * 0.10);
  }

  @override
  Future<PlacedOrder> placeOrder(PlaceOrderRequest request) async {
    if (orderFailure case final error?) throw error;
    placed.add(request);
    return const PlacedOrder(id: '15', number: 'ORD-TEST000015');
  }
}
