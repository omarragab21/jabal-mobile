import 'package:dio/dio.dart';

import '../error/exceptions.dart';
import '../utils/json_reader.dart';

/// Single responsibility: translate a [DioException] into an [AppException].
class DioErrorMapper {
  const DioErrorMapper();

  AppException map(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutAppException();
      case DioExceptionType.connectionError:
        return const NetworkException();
      case DioExceptionType.cancel:
        return const CancelledException();
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode;
        if (code == 401) return const UnauthorizedException();
        if (code == 404) {
          return NotFoundException(_messageFrom(e.response));
        }
        return ServerException(
          _messageFrom(e.response),
          statusCode: code,
          fieldErrors: _fieldErrors(e.response?.data),
        );
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return UnknownException(e.message ?? 'Something went wrong');
    }
  }

  String _messageFrom(Response<dynamic>? response) {
    final data = response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'] as String;
    }
    return response?.statusMessage ?? 'Server error';
  }

  /// Laravel's `{errors: {field: [message, ...]}}`.
  Map<String, List<String>> _fieldErrors(Object? data) {
    if (data is! Map) return const {};
    return {
      for (final entry in JsonReader.map(data['errors']).entries)
        entry.key: [
          if (entry.value case final List<Object?> messages)
            for (final message in messages) '$message'
          else
            '${entry.value}',
        ],
    };
  }
}
