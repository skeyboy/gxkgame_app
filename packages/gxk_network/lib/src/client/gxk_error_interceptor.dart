import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';

/// Normalises every [DioException] into an [AppFailure] carried in `error`.
///
/// Repositories rethrow `e.error as AppFailure`, so the presentation layer only
/// deals with one error type.
class GxkErrorInterceptor extends Interceptor {
  const GxkErrorInterceptor();

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    handler.next(err.copyWith(error: _map(err)));
  }

  AppFailure _map(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppFailure.timeout();
      case DioExceptionType.connectionError:
        return const AppFailure.network();
      case DioExceptionType.badResponse:
        final int? status = err.response?.statusCode;
        if (status == 401) return const AppFailure.unauthorized();
        if (status == 404) return const AppFailure.network('资源不存在 (404)');
        return AppFailure.network('服务异常 (HTTP $status)');
      case DioExceptionType.cancel:
        return const AppFailure.network('请求已取消');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return AppFailure.network(err.message ?? '网络连接失败');
      case DioExceptionType.transformTimeout:
        return const AppFailure.timeout('响应解析超时');
    }
  }
}
