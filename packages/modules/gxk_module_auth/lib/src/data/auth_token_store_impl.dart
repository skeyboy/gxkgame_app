import 'package:gxk_core/gxk_core.dart';

/// In-memory [AuthTokenStore] for tests and environments without a keychain.
/// Production DI registers [SecureStorageAuthTokenStore] under the same contract.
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

  @override
  Future<void> restore() async {}
}
