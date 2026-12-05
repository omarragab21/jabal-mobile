import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/order.dart';
import '../models/order_model.dart';
import 'orders_remote_data_source.dart';

/// `/v1/mobile/orders`.
class ApiOrdersRemoteDataSource implements OrdersRemoteDataSource {
  const ApiOrdersRemoteDataSource(this._client, {required this.languageCode});

  final ApiClient _client;

  /// The language product names are shown in.
  final String Function() languageCode;

  @override
  Future<List<Order>> fetchOrders() async {
    final items = await fetchAllPages(_client, '/v1/mobile/orders');
    final language = languageCode();
    return [for (final item in items) OrderModel.fromJson(item, language)];
  }

  @override
  Future<Order> fetchOrder(String id) async {
    final json = JsonReader.map(
      await _client.get('/v1/mobile/orders/${Uri.encodeComponent(id)}'),
    );
    final data = JsonReader.map(json['data']);
    if (JsonReader.string(data['id']) != id) throw const NotFoundException();
    return OrderModel.fromJson(data, languageCode());
  }
}
