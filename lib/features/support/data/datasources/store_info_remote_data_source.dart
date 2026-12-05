import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../models/store_info_model.dart';
import '../../domain/entities/store_info.dart';

/// Where the store's contact details come from. Throws an `AppException`.
abstract interface class StoreInfoRemoteDataSource {
  Future<StoreInfo> fetchStoreInfo();
}

/// The site settings of the real backend.
class ApiStoreInfoRemoteDataSource implements StoreInfoRemoteDataSource {
  const ApiStoreInfoRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<StoreInfo> fetchStoreInfo() async {
    final json = JsonReader.map(await _client.get('/v1/mobile/settings'));
    return StoreInfoModel.fromSettings(JsonReader.map(json['data']));
  }
}
