import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/features/orders/data/datasources/orders_remote_data_source.dart';
import 'package:dr_jabel/features/orders/data/models/order_model.dart';
import 'package:dr_jabel/features/orders/domain/entities/order.dart';

/// One order as `/v1/mobile/orders` answers it.
Map<String, dynamic> orderJson({
  int id = 15,
  String number = 'ORD-TEST000015',
  String status = 'pending',
  String createdAt = '2026-12-04T09:15:00+00:00',
}) => {
  'id': id,
  'order_number': number,
  'status': status,
  'payment_status': 'unpaid',
  'payment_method': 'cash_on_delivery',
  'subtotal': 90,
  'discount': 0,
  'shipping_cost': 0,
  'tax_amount': 0,
  'total_amount': 90,
  'shipping_address': 'شارع التحلية - المنزل - +962791234567',
  'notes': null,
  'shipped_at': null,
  'delivered_at': null,
  'created_at': createdAt,
  'updated_at': createdAt,
  'items': [
    {
      'id': 31,
      'product_name': 'جبل فيتامين سي',
      'quantity': 2,
      'unit_price': 45,
      'total_price': 90,
      'description': null,
      'product': {
        'name': 'جبل فيتامين سي',
        'image_url': 'https://example.com/storage/products/c.jpg',
        'translations': {
          'en': {'name': 'Jabel Vitamin C'},
        },
      },
    },
  ],
};

class FakeOrdersRemote implements OrdersRemoteDataSource {
  FakeOrdersRemote([List<Map<String, dynamic>>? records])
    : records = records ?? [];

  final List<Map<String, dynamic>> records;
  AppException? failure;

  @override
  Future<List<Order>> fetchOrders() async {
    if (failure case final error?) throw error;
    return [for (final json in records) OrderModel.fromJson(json, 'ar')];
  }

  @override
  Future<Order> fetchOrder(String id) async {
    final orders = await fetchOrders();
    return orders.firstWhere(
      (o) => o.id == id,
      orElse: () => throw const NotFoundException(),
    );
  }
}
