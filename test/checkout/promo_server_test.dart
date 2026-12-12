import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/error/failures.dart';
import 'package:dr_jabel/core/network/api_client.dart';
import 'package:dr_jabel/features/checkout/data/datasources/api_checkout_remote_data_source.dart';
import 'package:dr_jabel/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';
import 'package:dr_jabel/features/checkout/domain/services/promo_refusal.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers each path with a body, or throws what is given for it.
class _Client implements ApiClient {
  _Client(this.answers);
  final Map<String, Object> answers;
  final Map<String, Object?> sent = {};

  @override
  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) async {
    sent[path] = data;
    final answer = answers[path]!;
    if (answer is AppException) throw answer;
    return {'data': answer};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

const _apply = '/v1/mobile/discounts/apply';
const _calculate = '/v1/mobile/orders/calculate';
const _lines = [OrderLineRequest(productId: 292, quantity: 1)];
const _accepted = {'code': 'QAFIX15', 'discount_amount': 15};

ServerException _refusal(String message, [String field = 'code']) =>
    ServerException(
      message,
      statusCode: 422,
      fieldErrors: {
        field: [message],
      },
    );

Future<Failure?> _failureOf(_Client client) async {
  final repository = CheckoutRepositoryImpl(
    ApiCheckoutRemoteDataSource(client),
  );
  final result = await repository.validatePromo('QAFIX15', 44, _lines);
  return result.when(success: (_) => null, failure: (f) => f);
}

void main() {
  test("the server's messages are read into reasons", () {
    PromoRefusalReason reason(String m) => PromoRefusal.parse(m).reason;
    final minimum = PromoRefusal.parse(
      'Minimum order amount of 50.00 is required to use this code.',
    );
    expect(minimum.reason, PromoRefusalReason.minimumOrder);
    expect(minimum.amount, '50.00');
    expect(
      reason('This discount code has expired or is currently inactive.'),
      PromoRefusalReason.expired,
    );
    expect(
      reason('You have already reached the maximum usage limit for this code.'),
      PromoRefusalReason.customerUsageLimit,
    );
    expect(
      reason('This code has reached its maximum usage limit.'),
      PromoRefusalReason.usageLimit,
    );
    expect(
      reason('This coupon code cannot be combined with active offers.'),
      PromoRefusalReason.notWithOffers,
    );
    expect(
      reason('The entered discount code is invalid.'),
      PromoRefusalReason.invalid,
    );
  });

  test('a refusal by apply keeps its reason', () async {
    const message = 'Minimum order amount of 50.00 is required.';
    final failure = await _failureOf(_Client({_apply: _refusal(message)}));
    expect(failure, isA<InvalidPromoCodeFailure>());
    expect(failure?.message, message);
  });

  test('the calculation gets the code and may refuse it', () async {
    const message = 'This coupon code cannot be combined with active offers.';
    final client = _Client({
      _apply: _accepted,
      _calculate: _refusal(message, 'coupon_code'),
    });
    final failure = await _failureOf(client);
    expect(failure, isA<InvalidPromoCodeFailure>());
    expect(failure?.message, message);
    expect((client.sent[_calculate]! as Map)['coupon_code'], 'QAFIX15');
  });

  test("the calculation's coupon discount is the one used", () async {
    final repository = CheckoutRepositoryImpl(
      ApiCheckoutRemoteDataSource(
        _Client({
          _apply: _accepted,
          _calculate: {
            'gross_subtotal': 55,
            'offer_discount': 11,
            'coupon_discount': 4.4,
          },
        }),
      ),
    );
    final result = await repository.validatePromo('QAFIX15', 44, _lines);
    final promo = result.when(success: (p) => p, failure: (_) => null);
    expect(promo?.amount, 4.4);
    expect(promo?.quote?.offerDiscount, 11);
  });

  test('a problem with the items is not blamed on the code', () async {
    final failure = await _failureOf(
      _Client({
        _apply: _accepted,
        _calculate: _refusal('Out of stock', 'items.0.quantity'),
      }),
    );
    expect(failure, isA<ServerFailure>());
  });
}
