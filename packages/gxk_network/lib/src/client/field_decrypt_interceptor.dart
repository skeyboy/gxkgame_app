import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';

/// Decrypts AES-256-CBC field ciphertexts in JSON responses.
///
/// The server encrypts selected string fields individually (title, code,
/// contents, downLink, …) while the JSON envelope stays plaintext. This
/// interceptor walks the decoded body and replaces every string value that
/// decrypts cleanly with its plaintext, so Retrofit DTOs only ever see clear
/// text. Plaintext routes (e.g. `/game/getDetailById`) pass through untouched.
class FieldDecryptInterceptor extends Interceptor {
  FieldDecryptInterceptor(this._cipher);

  final FieldCipher _cipher;

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final Object? data = response.data;
    if (data is Map || data is List) {
      response.data = _cipher.deepDecrypt(data);
    }
    handler.next(response);
  }
}
