/// Coarse failure categories surfaced to the presentation layer.
enum FailureKind { network, timeout, unauthorized, business, parse, unknown }

/// Single error type thrown by repositories / APIs.
class AppFailure implements Exception {
  const AppFailure(this.kind, this.message, {this.code});

  const AppFailure.network([String message = '网络连接失败'])
      : this(FailureKind.network, message);

  const AppFailure.timeout([String message = '请求超时'])
      : this(FailureKind.timeout, message);

  const AppFailure.unauthorized([String message = '登录已过期，请重新登录'])
      : this(FailureKind.unauthorized, message, code: 401);

  const AppFailure.parse([String message = '数据解析失败'])
      : this(FailureKind.parse, message);

  const AppFailure.business(this.code, this.message) : kind = FailureKind.business;

  final FailureKind kind;
  final String message;
  final int? code;

  bool get isUnauthorized => kind == FailureKind.unauthorized;

  @override
  String toString() => 'AppFailure($kind, code: $code, message: $message)';
}
