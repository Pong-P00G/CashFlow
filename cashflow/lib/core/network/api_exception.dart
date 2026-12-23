import 'package:dio/dio.dart';

enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  conflict,
  validation,
  server,
  cancelled,
  unknown,
}

/// Error raised by the REST layer. `message` is safe to show to users.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.type = ApiErrorType.unknown,
  });

  final String message;
  final int? statusCode;
  final ApiErrorType type;

  bool get isUnauthorized => type == ApiErrorType.unauthorized;

  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(
          'The request timed out. Check your connection and try again.',
          type: ApiErrorType.timeout,
        );
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
        return const ApiException(
          'Cannot reach the server. Check your connection and try again.',
          type: ApiErrorType.network,
        );
      case DioExceptionType.cancel:
        return const ApiException(
          'The request was cancelled.',
          type: ApiErrorType.cancelled,
        );
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        final detail = _detailFrom(error.response?.data);
        return ApiException(
          detail ?? _defaultMessage(status),
          statusCode: status,
          type: _typeFor(status),
        );
      case DioExceptionType.unknown:
        return ApiException(
          error.message?.isNotEmpty == true
              ? 'Network error. Check your connection and try again.'
              : 'Something went wrong. Try again.',
          type: ApiErrorType.network,
        );
    }
  }

  static ApiErrorType _typeFor(int? status) {
    if (status == null) return ApiErrorType.unknown;
    if (status == 401) return ApiErrorType.unauthorized;
    if (status == 403) return ApiErrorType.forbidden;
    if (status == 404) return ApiErrorType.notFound;
    if (status == 409) return ApiErrorType.conflict;
    if (status == 422 || status == 400) return ApiErrorType.validation;
    if (status >= 500) return ApiErrorType.server;
    return ApiErrorType.unknown;
  }

  static String _defaultMessage(int? status) {
    if (status == 401) return 'Your session expired. Sign in again.';
    if (status == 403) return 'You do not have access to this resource.';
    if (status == 404) return 'The requested item was not found.';
    if (status == 409) return 'This change conflicts with existing data.';
    if (status == 422) return 'Some fields are not valid. Check and try again.';
    if (status != null && status >= 500) {
      return 'The server had a problem. Try again later.';
    }
    return 'Something went wrong. Try again.';
  }

  static String? _detailFrom(dynamic data) {
    if (data is Map) {
      final detail = data['detail'];
      if (detail is String && detail.trim().isNotEmpty) return detail;
      if (detail is List) {
        final parts = detail
            .map((item) {
              if (item is Map) {
                final field = item['loc'];
                final msg = item['msg'] ?? 'is not valid';
                if (field is List && field.isNotEmpty) {
                  return '${field.last}: $msg';
                }
                return msg.toString();
              }
              return item.toString();
            })
            .where((text) => text.isNotEmpty)
            .toList();
        if (parts.isNotEmpty) return parts.join('. ');
      }
      final message = data['message'];
      if (message is String && message.trim().isNotEmpty) return message;
    }
    return null;
  }

  @override
  String toString() => message;
}
