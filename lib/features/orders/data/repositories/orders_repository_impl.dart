import '../../../../core/utils/result.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_data_source.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  const OrdersRepositoryImpl(this._remote);

  final OrdersRemoteDataSource _remote;

  @override
  Future<Result<List<Order>>> getOrders() => guard(
    () async =>
        [...await _remote.fetchOrders()]
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  @override
  Future<Result<Order>> getOrder(String id) =>
      guard(() => _remote.fetchOrder(id));
}
