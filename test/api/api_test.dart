import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/network/dio_api_client.dart';
import 'package:dr_jabel/core/network/network_config.dart';
import 'package:dr_jabel/core/network/token_provider.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/core/utils/media_url.dart';
import 'package:dr_jabel/features/auth/data/datasources/api_auth_remote_data_source.dart';
import 'package:dr_jabel/features/cart/data/datasources/api_cart_catalogue.dart';
import 'package:dr_jabel/features/cart/data/repositories/stored_cart_repository.dart';
import 'package:dr_jabel/features/cart/domain/entities/cart_line.dart';
import 'package:dr_jabel/features/checkout/data/datasources/api_checkout_remote_data_source.dart';
import 'package:dr_jabel/features/checkout/data/datasources/checkout_remote_data_source.dart';
import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';
import 'package:dr_jabel/features/home/presentation/cubit/favorites_cubit.dart';
import 'package:dr_jabel/features/legal/data/datasources/api_legal_data_source.dart';
import 'package:dr_jabel/features/legal/domain/entities/legal_document.dart';
import 'package:dr_jabel/features/orders/data/models/order_model.dart';
import 'package:dr_jabel/features/orders/domain/entities/order.dart';
import 'package:dr_jabel/features/orders/domain/entities/order_status.dart';
import 'package:dr_jabel/features/product_details/data/datasources/api_product_details_remote_data_source.dart';
import 'package:dr_jabel/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_api_client.dart';
import '../fakes/fake_orders.dart';

const _user = {
  'id': 84,
  'name': 'QA',
  'status': null,
  'phone_number': null,
  'email': 'qa@example.com',
  'image_url': null,
  'created_at': '2026-12-04T10:00:00+00:00',
};

/// Answers every request with [status] and [body]; remembers the headers.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.status, this.body);

  int status;
  Object body;
  Map<String, dynamic> headers = const {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers = options.headers;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Token implements TokenProvider {
  String? token = 'abc';

  @override
  Future<String?> getAccessToken() async => token;
}

void main() {
  group('HTTP client', () {
    (DioApiClient, _Adapter, List<void>) make(int status, Object body) {
      final adapter = _Adapter(status, body);
      final expired = <void>[];
      final client = DioApiClient(
        config: const NetworkConfig(enableLogging: false),
        tokenProvider: _Token(),
        languageCode: () => 'ar',
        onSessionExpired: () async => expired.add(null),
        dio: Dio()..httpClientAdapter = adapter,
      );
      return (client, adapter, expired);
    }

    test('sends the token and the language', () async {
      final (client, adapter, _) = make(200, {});
      await client.get('/v1/mobile/profile');
      expect(adapter.headers['Authorization'], 'Bearer abc');
      expect(adapter.headers['Accept-Language'], 'ar');
    });

    test('401 ends the session, except while logging out', () async {
      final (client, _, expired) = make(401, {'message': 'Unauthenticated.'});
      await expectLater(
        client.post('/v1/auth/logout'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(expired, isEmpty);
      await expectLater(
        client.get('/v1/mobile/profile'),
        throwsA(isA<UnauthorizedException>()),
      );
      expect(expired, hasLength(1));
    });

    test('422 keeps the field messages', () async {
      final (client, _, _) = make(422, {
        'message': 'Validation error.',
        'errors': {
          'email': ['The email has already been taken.'],
        },
      });
      await expectLater(
        client.post('/v1/auth/register'),
        throwsA(
          isA<ServerException>().having(
            (e) => e.fieldErrors['email'],
            'email',
            ['The email has already been taken.'],
          ),
        ),
      );
    });
  });

  group('auth and profile', () {
    test('login reads the token and the user', () async {
      final client = FakeApiClient((_) => {'token': 't1', 'user': _user});
      final session = await ApiAuthRemoteDataSource(
        client,
      ).login(email: 'qa@example.com', password: 'x');
      expect(session.token, 't1');
      expect(session.user.id, '84');
      expect(session.user.phone, isNull);
      expect(session.user.createdAt, DateTime.utc(2026, 12, 4, 10));
      expect(client.calls.single.path, '/v1/auth/login');
    });

    test('an answer without a token is an error, not a session', () {
      final client = FakeApiClient((_) => {'user': _user});
      expect(
        ApiAuthRemoteDataSource(client).login(email: 'a', password: 'b'),
        throwsA(isA<ServerException>()),
      );
    });

    test('profile update sends only what changed', () async {
      final client = FakeApiClient((_) => {'data': _user});
      await ApiProfileRemoteDataSource(client).updateProfile(name: 'New');
      expect(client.calls.single.data, {'name': 'New'});
    });
  });

  group('cart', () {
    test(
      'rows survive a restart; unreadable storage is an empty cart',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = await SharedPrefsStorage.create();
        final cart = StoredCartRepository(storage);
        await cart.addItem(1);
        await cart.addItem(1, quantity: 2);
        await cart.addItem(2);
        expect(await StoredCartRepository(storage).getLines(), const [
          CartLine(productId: 1, quantity: 3),
          CartLine(productId: 2, quantity: 1),
        ]);
        await storage.setString('cart_lines', '{broken');
        expect(await cart.getLines(), isEmpty);
      },
    );

    test('products come from the server; a removed one is left out', () async {
      final client = FakeApiClient((call) {
        if (call.path.endsWith('/2')) throw const NotFoundException();
        return {
          'data': {'id': 1, 'name': 'C', 'price': 45, 'number': 3},
        };
      });
      final result = await ApiCartCatalogue(client).productsByIds([1, 2], 'ar');
      final products = result.when(success: (p) => p, failure: (_) => null)!;
      expect(products.single.id, 1);
      expect(products.single.finalPrice, 45);
    });
  });

  group('catalogue', () {
    test(
      'the description is product_description; pictures are fixed',
      () async {
        final client = FakeApiClient(
          (_) => {
            'data': {
              'id': 5,
              'name': 'C',
              'product_description': 'About it',
              'price': 10,
              'images': [
                {'image_url': 'https://x.com/storage/a.jpg'},
              ],
            },
          },
        );
        final product = await ApiProductDetailsRemoteDataSource(
          client,
        ).fetchProduct(5, 'ar');
        expect(product.description, 'About it');
        expect(product.images, ['https://x.com/public/storage/a.jpg']);
        expect(
          mediaUrl('https://x.com/public/storage/a.jpg'),
          'https://x.com/public/storage/a.jpg',
        );
      },
    );

    test('a refused favourite is undone and reported', () async {
      final remote = FakeWishlistRemote()..failure = const NetworkException();
      final failures = <Object>[];
      final favorites = FavoritesCubit(remote, onFailure: failures.add);
      await favorites.toggleId(3);
      expect(favorites.state, isEmpty);
      expect(failures, hasLength(1));
      remote
        ..failure = null
        ..ids.add(9);
      await favorites.load();
      expect(favorites.state, {9});
      favorites.clear();
      expect(favorites.state, isEmpty);
      await favorites.close();
    });
  });

  group('checkout', () {
    test('delivery rules come from the settings', () async {
      final client = FakeApiClient(
        (_) => {
          'data': {
            'default_shipping_cost': '15',
            'free_delivery_threshold': '100',
            'tax_rate': '0.15',
          },
        },
      );
      expect(
        await ApiCheckoutRemoteDataSource(client).fetchOptions(),
        const CheckoutOptions(
          deliveryFee: 15,
          freeDeliveryThreshold: 100,
          taxRate: 15,
        ),
      );
    });

    test('the order body is what the server expects', () async {
      final client = FakeApiClient(
        (_) => {
          'data': {'id': 15, 'order_number': 'ORD-1'},
        },
      );
      final placed = await ApiCheckoutRemoteDataSource(client).placeOrder(
        const PlaceOrderRequest(
          lines: [OrderLineRequest(productId: 281, quantity: 2)],
          shippingAddress: 'Street',
          shippingCost: 0,
        ),
      );
      expect(placed, const PlacedOrder(id: '15', number: 'ORD-1'));
      expect(client.calls.single.data, {
        'items': [
          {'product_id': 281, 'quantity': 2},
        ],
        'shipping_address': 'Street',
        'billing_address': 'Street',
        'payment_method': 'cash_on_delivery',
        'shipping_cost': 0.0,
      });
    });

    test('a refused code is "invalid"; server trouble is not', () async {
      Future<Object?> attempt(ServerException error) async {
        try {
          await ApiCheckoutRemoteDataSource(
            FakeApiClient((_) => throw error),
          ).validatePromo('X', 10);
        } on ServerException catch (e) {
          return e.message;
        }
        return null;
      }

      expect(
        await attempt(const ServerException('bad', statusCode: 422)),
        CheckoutErrorCodes.invalidPromo,
      );
      expect(
        await attempt(const ServerException('down', statusCode: 500)),
        'down',
      );
    });
  });

  group('orders', () {
    test('reads the server order, translated, with local dates', () {
      final order = OrderModel.fromJson(orderJson(), 'en');
      expect(order.items.single.name, 'Jabel Vitamin C');
      expect(
        order.items.single.imageUrl,
        'https://example.com/public/storage/products/c.jpg',
      );
      expect(order.createdAt, DateTime.utc(2026, 12, 4, 9, 15).toLocal());
      expect(order.createdAt.isUtc, isFalse);
      expect(order.status, OrderStatus.pendingApproval);
      expect(order.payment.method, PaymentMethod.cash);
      expect(order.timeline.first.time, order.createdAt);
      expect(order.timeline.last.time, isNull);
    });

    test('a cancelled order ends its journey there', () {
      final order = OrderModel.fromJson(orderJson(status: 'cancelled'), 'ar');
      expect(order.timeline.last.kind, TimelineStepKind.cancelled);
    });
  });

  group('legal pages', () {
    const setting = {
      'terms': {
        'banner': {'text_ar': 'مقدمة', 'text_en': null},
        'sections': [
          {'title_ar': 'ثاني', 'text_ar': 'ب', 'position': 2},
          {'title_ar': 'أول', 'text_ar': 'أ', 'position': 1},
        ],
      },
    };

    test('sections come from the settings, in order', () {
      final doc = ApiLegalDataSource.parse(
        setting,
        LegalDocumentType.terms,
        'ar',
      );
      expect(doc.intro, 'مقدمة');
      expect(doc.sections.map((s) => s.heading), ['أول', 'ثاني']);
    });

    test('a page the store did not write is not made up', () {
      expect(
        () =>
            ApiLegalDataSource.parse(setting, LegalDocumentType.privacy, 'ar'),
        throwsA(isA<NotFoundException>()),
      );
    });
  });
}
