import 'package:dio/dio.dart';

/// Asks the server to answer in the app's language, unless a request already
/// named one.
class LanguageInterceptor extends Interceptor {
  LanguageInterceptor(this._languageCode);

  final String Function() _languageCode;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('Accept-Language', _languageCode);
    handler.next(options);
  }
}
