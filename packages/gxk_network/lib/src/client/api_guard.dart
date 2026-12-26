import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';

/// Runs a Retrofit call and translates transport / decoding errors into
/// [AppFailure]. Business failures (`code != 0`) are thrown by repositories
/// themselves and pass through untouched.
Future<T> guardGxkApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on AppFailure {
    rethrow;
  } on DioException catch (e, st) {
    final Object? mapped = e.error;
    if (mapped is AppFailure) {
      Error.throwWithStackTrace(mapped, st);
    }
    Error.throwWithStackTrace(AppFailure.network(e.message ?? '网络连接失败'), st);
  } catch (e, st) {
    Error.throwWithStackTrace(AppFailure.parse('数据解析失败: $e'), st);
  }
}
