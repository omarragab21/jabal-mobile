import 'package:dr_jabel/core/network/api_client.dart';

/// One call the code made.
typedef ApiCall = ({String method, String path, Object? data, Map? query});

/// Answers with what [respond] returns (throw there to fail the call) and
/// remembers every call.
class FakeApiClient implements ApiClient {
  FakeApiClient(this.respond);

  Object? Function(ApiCall call) respond;
  final List<ApiCall> calls = [];

  Future<Object?> _call(
    String method,
    String path, {
    Object? data,
    Map? query,
  }) async {
    final call = (method: method, path: path, data: data, query: query);
    calls.add(call);
    return respond(call);
  }

  @override
  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) => _call('GET', path, query: queryParameters);

  @override
  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) => _call('POST', path, data: data, query: queryParameters);

  @override
  Future<dynamic> put(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) => _call('PUT', path, data: data, query: queryParameters);

  @override
  Future<dynamic> patch(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) => _call('PATCH', path, data: data, query: queryParameters);

  @override
  Future<dynamic> delete(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
  }) => _call('DELETE', path, data: data, query: queryParameters);
}
