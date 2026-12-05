import 'package:dio/dio.dart';

import '../token_provider.dart';

/// Adds the `Authorization: Bearer <token>` header when a token exists, and
/// reports a token the server no longer accepts.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenProvider, {Future<void> Function()? onExpired})
    : _onExpired = onExpired;

  final TokenProvider _tokenProvider;
  final Future<void> Function()? _onExpired;

  static const String _header = 'Authorization';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenProvider.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers[_header] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final sent = err.requestOptions.headers[_header];
    if (err.response?.statusCode == 401 &&
        sent != null &&
        !err.requestOptions.path.endsWith('/auth/logout')) {
      // A late answer to an older token must not end a newer session.
      final current = await _tokenProvider.getAccessToken();
      if (current != null && sent == 'Bearer $current') {
        await _onExpired?.call();
      }
    }
    handler.next(err);
  }
}
