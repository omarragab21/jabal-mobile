import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import 'search_remote_data_source.dart';

/// The backend has no suggestions endpoint, so the suggestions are the names
/// of the products its search finds.
class ApiSearchRemoteDataSource implements SearchRemoteDataSource {
  const ApiSearchRemoteDataSource(this._client);

  final ApiClient _client;

  static const int _limit = 10;

  @override
  Future<List<String>> fetchSuggestions(
    String query,
    String languageCode,
  ) async {
    final json = JsonReader.map(
      await _client.get(
        '/v1/mobile/products/all-products',
        queryParameters: {'is_active': 1, 'search': query, 'per_page': _limit},
        headers: {'Accept-Language': languageCode},
      ),
    );
    final names = <String>{
      for (final item in JsonReader.mapList(json['data']))
        JsonReader.translated(item, 'name', languageCode),
    }..remove('');
    return names.take(_limit).toList();
  }
}
