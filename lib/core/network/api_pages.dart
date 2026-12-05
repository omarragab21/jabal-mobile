import '../utils/json_reader.dart';
import 'api_client.dart';

/// Reads every page of a Laravel list (`{data: [...], meta: {last_page}}`).
/// A list without `meta` is a single page.
Future<List<Map<String, dynamic>>> fetchAllPages(
  ApiClient client,
  String path, {
  Map<String, dynamic>? query,
  Map<String, dynamic>? headers,
  int maxPages = 30,
}) async {
  final items = <Map<String, dynamic>>[];
  for (var page = 1; page <= maxPages; page++) {
    final json = JsonReader.map(
      await client.get(
        path,
        queryParameters: {...?query, 'per_page': 100, 'page': page},
        headers: headers,
      ),
    );
    items.addAll(JsonReader.mapList(json['data']));
    final last = JsonReader.integer(
      JsonReader.map(json['meta'])['last_page'],
      1,
    );
    if (page >= last) break;
  }
  return items;
}
