import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_module_auth/src/data/secure_key_value_store.dart';
import 'package:gxk_module_auth/src/data/secure_storage_auth_token_store.dart';

class _FakeStore implements SecureKeyValueStore {
  final Map<String, String> data = <String, String>{};
  bool failReads = false;

  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('keychain locked');
    return data[key];
  }

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> delete(String key) async => data.remove(key);
}

void main() {
  test('restore loads persisted token and exposes it synchronously', () async {
    final _FakeStore store = _FakeStore()
      ..data[SecureStorageAuthTokenStore.tokenKey] = 'persisted.jwt';
    final SecureStorageAuthTokenStore tokenStore = SecureStorageAuthTokenStore(store);

    expect(tokenStore.hasToken, isFalse);
    await tokenStore.restore();
    expect(tokenStore.accessToken, 'persisted.jwt');
    expect(tokenStore.hasToken, isTrue);
  });

  test('saveToken mirrors in memory and persists asynchronously', () async {
    final _FakeStore store = _FakeStore();
    final SecureStorageAuthTokenStore tokenStore = SecureStorageAuthTokenStore(store);

    tokenStore.saveToken('fresh.jwt');
    expect(tokenStore.accessToken, 'fresh.jwt');
    await Future<void>.delayed(Duration.zero);
    expect(store.data[SecureStorageAuthTokenStore.tokenKey], 'fresh.jwt');
  });

  test('clearToken wipes both memory and keychain', () async {
    final _FakeStore store = _FakeStore()
      ..data[SecureStorageAuthTokenStore.tokenKey] = 'old.jwt';
    final SecureStorageAuthTokenStore tokenStore = SecureStorageAuthTokenStore(store);
    await tokenStore.restore();

    tokenStore.clearToken();
    expect(tokenStore.hasToken, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(store.data.containsKey(SecureStorageAuthTokenStore.tokenKey), isFalse);
  });

  test('restore degrades to in-memory when keychain is unavailable', () async {
    final _FakeStore store = _FakeStore()..failReads = true;
    final SecureStorageAuthTokenStore tokenStore = SecureStorageAuthTokenStore(store);

    await tokenStore.restore();
    expect(tokenStore.hasToken, isFalse);
    tokenStore.saveToken('memory-only');
    expect(tokenStore.accessToken, 'memory-only');
  });
}
