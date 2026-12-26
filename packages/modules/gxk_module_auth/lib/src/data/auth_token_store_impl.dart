import 'package:gxk_core/gxk_core.dart';
import 'package:injectable/injectable.dart';

/// In-memory [AuthTokenStore] registered under the core contract so the network
/// layer can read the bearer token without depending on this module.
///
/// Persisting the token (secure storage) is an implementation detail left for
/// a later milestone; the interface stays the same.
@LazySingleton(as: AuthTokenStore)
class InMemoryAuthTokenStore implements AuthTokenStore {
  String? _token;

  @override
  String? get accessToken => _token;

  @override
  bool get hasToken => _token != null && _token!.isNotEmpty;

  @override
  void saveToken(String token) => _token = token;

  @override
  void clearToken() => _token = null;
}
