import '../../domain/entities/order.dart';

/// Where orders come from. Calls throw an `AppException`.
abstract interface class OrdersRemoteDataSource {
  Future<List<Order>> fetchOrders();

  Future<Order> fetchOrder(String id);
}
