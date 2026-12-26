import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';

/// Injects `Authorization: Bearer <token>` when the auth module holds a token.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokenStore);

  final AuthTokenStore _tokenStore;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final String? token = _tokenStore.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] =
          token.startsWith('Bearer ') ? token : 'Bearer $token';
    }
    handler.next(options);
  }
}
