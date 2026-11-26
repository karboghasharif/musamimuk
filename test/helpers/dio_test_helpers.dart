import 'package:dio/dio.dart';

/// Shared Dio stub used by repository / bloc unit tests.
Dio dioReturning(
  Map<String, dynamic> body, {
  int status = 200,
  void Function(RequestOptions request)? onRequest,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://example.test/api/v1/',
      validateStatus: (_) => true,
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        onRequest?.call(options);
        if (status >= 400) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: status,
                data: body,
              ),
              type: DioExceptionType.badResponse,
            ),
          );
          return;
        }
        handler.resolve(
          Response<Map<String, dynamic>>(
            requestOptions: options,
            statusCode: status,
            data: body,
          ),
        );
      },
    ),
  );
  return dio;
}
