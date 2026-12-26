/// Cross-layer contract for the current access token.
///
/// The network layer only reads [accessToken] to build the `Authorization`
/// header; the auth module implements the full interface and registers it in
/// the DI container.
abstract interface class AuthTokenStore {
  String? get accessToken;

  bool get hasToken => accessToken != null && accessToken!.isNotEmpty;

  void saveToken(String token);

  void clearToken();

  /// Restores a previously persisted token before the network layer reads it.
  /// In-memory implementations keep the default no-op.
  Future<void> restore() async {}
}
