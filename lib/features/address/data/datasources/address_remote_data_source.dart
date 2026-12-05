import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';

/// The saved addresses on the server. Every call throws an `AppException` on
/// failure.
abstract interface class AddressRemoteDataSource {
  Future<List<Map<String, dynamic>>> fetchAll();

  /// Returns the saved record.
  Future<Map<String, dynamic>> create(Map<String, dynamic> body);

  Future<Map<String, dynamic>> update(String id, Map<String, dynamic> body);

  Future<void> delete(String id);

  Future<void> setDefault(String id);
}

/// `/v1/mobile/addresses`.
class ApiAddressRemoteDataSource implements AddressRemoteDataSource {
  const ApiAddressRemoteDataSource(this._client);

  final ApiClient _client;

  static const String _path = '/v1/mobile/addresses';

  Map<String, dynamic> _data(Object? response) =>
      JsonReader.map(JsonReader.map(response)['data']);

  @override
  Future<List<Map<String, dynamic>>> fetchAll() async =>
      JsonReader.mapList(JsonReader.map(await _client.get(_path))['data']);

  @override
  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async =>
      _data(await _client.post(_path, data: body));

  @override
  Future<Map<String, dynamic>> update(
    String id,
    Map<String, dynamic> body,
  ) async => _data(await _client.put('$_path/$id', data: body));

  @override
  Future<void> delete(String id) => _client.delete('$_path/$id');

  @override
  Future<void> setDefault(String id) => _client.patch('$_path/$id/set-default');
}
