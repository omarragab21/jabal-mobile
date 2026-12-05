import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/checkout_entities.dart';
import '../models/checkout_models.dart';
import 'checkout_remote_data_source.dart';

/// `/v1/mobile` settings, discounts and orders.
class ApiCheckoutRemoteDataSource implements CheckoutRemoteDataSource {
  const ApiCheckoutRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<CheckoutOptions> fetchOptions() async {
    final json = JsonReader.map(await _client.get('/v1/mobile/settings'));
    return CheckoutModels.options(JsonReader.map(json['data']));
  }

  @override
  Future<PromoDiscount> validatePromo(String code, double subtotal) async {
    const invalid = ServerException(
      CheckoutErrorCodes.invalidPromo,
      statusCode: 422,
    );
    final Object? response;
    try {
      response = await _client.post(
        '/v1/mobile/discounts/apply',
        data: {'code': code, 'subtotal': subtotal},
      );
    } on ServerException catch (e) {
      if (e.statusCode == 422) throw invalid;
      rethrow;
    }
    final data = JsonReader.map(JsonReader.map(response)['data']);
    final promo = CheckoutModels.promo(data, code);
    if (promo.amount <= 0) throw invalid;
    return promo;
  }

  @override
  Future<PlacedOrder> placeOrder(PlaceOrderRequest request) async {
    final json = JsonReader.map(
      await _client.post(
        '/v1/mobile/orders',
        data: CheckoutModels.orderBody(request),
      ),
    );
    final order = CheckoutModels.placedOrder(JsonReader.map(json['data']));
    if (order.id.isEmpty) {
      throw const ServerException('The order was not confirmed');
    }
    return order;
  }
}
