import '../../../../core/utils/result.dart';
import '../entities/order.dart';
import '../repositories/orders_repository.dart';

class GetOrders {
  const GetOrders(this._repository);
  final OrdersRepository _repository;

  Future<Result<List<Order>>> call() => _repository.getOrders();
}

class GetOrderDetails {
  const GetOrderDetails(this._repository);
  final OrdersRepository _repository;

  Future<Result<Order>> call(String id) => _repository.getOrder(id);
}
