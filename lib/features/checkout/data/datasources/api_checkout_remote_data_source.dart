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

  /// `discounts/apply` checks the code against the amount; only the order
  /// calculation sees the products, so it has the last word (a code that does
  /// not go with offers) and says what the code really takes off.
  @override
  Future<PromoDiscount> validatePromo(
    String code,
    double subtotal,
    List<OrderLineRequest> lines,
  ) async {
    final response = await _refusable(
      () => _client.post(
        '/v1/mobile/discounts/apply',
        data: {'code': code, 'subtotal': subtotal},
      ),
    );
    final data = JsonReader.map(JsonReader.map(response)['data']);
    final promo = CheckoutModels.promo(data, code);
    if (promo.amount <= 0) throw const PromoRefusedException();
    if (lines.isEmpty) return promo;
    final priced = await quote(lines, couponCode: promo.code);
    final amount = priced.couponDiscount ?? promo.amount;
    if (amount <= 0) throw const PromoRefusedException();
    return PromoDiscount(code: promo.code, amount: amount, quote: priced);
  }

  @override
  Future<OfferQuote> quote(
    List<OrderLineRequest> lines, {
    String? couponCode,
  }) async {
    Future<Object?> calculate() => _client.post(
      '/v1/mobile/orders/calculate',
      data: {
        'items': [
          for (final line in lines)
            {'product_id': line.productId, 'quantity': line.quantity},
        ],
        'coupon_code': ?couponCode,
      },
    );
    final response = couponCode == null
        ? await calculate()
        : await _refusable(calculate);
    final data = JsonReader.map(JsonReader.map(response)['data']);
    return OfferQuote(
      grossSubtotal: JsonReader.decimalOrNull(data['gross_subtotal']) ?? 0,
      offerDiscount: JsonReader.decimalOrNull(data['offer_discount']) ?? 0,
      couponDiscount: JsonReader.decimalOrNull(data['coupon_discount']),
    );
  }

  /// A 422 about the code keeps the server's reason.
  Future<Object?> _refusable(Future<Object?> Function() call) async {
    try {
      return await call();
    } on ServerException catch (e) {
      final aboutItems =
          e.fieldErrors.isNotEmpty &&
          e.fieldErrors.keys.every((field) => field.startsWith('items'));
      if (e.statusCode == 422 && !aboutItems) {
        throw PromoRefusedException(e.message);
      }
      rethrow;
    }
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
