import '../../../../core/utils/result.dart';
import '../entities/order.dart';

abstract interface class OrdersRepository {
  /// All the customer's orders, newest first.
  Future<Result<List<Order>>> getOrders();

  Future<Result<Order>> getOrder(String id);
}
