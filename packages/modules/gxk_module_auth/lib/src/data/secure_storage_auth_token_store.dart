import 'dart:async';

import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_auth/src/data/secure_key_value_store.dart';
import 'package:injectable/injectable.dart';

/// [AuthTokenStore] backed by OS keychain via [SecureKeyValueStore].
///
/// The network interceptor reads [accessToken] synchronously, so the token is
/// mirrored in memory. Call [restore] once during app bootstrap before the
/// first API request; writes update memory immediately and persist asynchronously.
@LazySingleton(as: AuthTokenStore)
class SecureStorageAuthTokenStore implements AuthTokenStore {
  SecureStorageAuthTokenStore(this._store);

  static const String tokenKey = 'gxk_access_token';

  final SecureKeyValueStore _store;

  String? _token;

  @override
  String? get accessToken => _token;

  @override
  bool get hasToken => _token != null && _token!.isNotEmpty;

  @override
  Future<void> restore() async {
    try {
      _token = await _store.read(tokenKey);
    } catch (_) {
      // Keychain unavailable (e.g. unit tests): fall back to in-memory only.
      _token = null;
    }
  }

  @override
  void saveToken(String token) {
    _token = token;
    unawaited(_store.write(tokenKey, token).catchError((Object _) {}));
  }

  @override
  void clearToken() {
    _token = null;
    unawaited(_store.delete(tokenKey).catchError((Object _) {}));
  }
}
