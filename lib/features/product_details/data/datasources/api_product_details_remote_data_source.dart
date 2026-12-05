import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/product_details.dart';
import '../models/product_details_model.dart';
import 'product_details_remote_data_source.dart';

/// `GET /v1/mobile/products/{id}`.
class ApiProductDetailsRemoteDataSource
    implements ProductDetailsRemoteDataSource {
  const ApiProductDetailsRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<ProductDetails> fetchProduct(int id, String languageCode) async {
    final json = JsonReader.map(
      await _client.get(
        '/v1/mobile/products/$id',
        headers: {'Accept-Language': languageCode},
      ),
    );
    final data = JsonReader.map(json['data'] ?? json);
    if (JsonReader.integer(data['id']) != id) {
      throw const NotFoundException();
    }
    return ProductDetailsModel.fromJson(data, languageCode);
  }
}
