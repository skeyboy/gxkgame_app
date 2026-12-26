import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:injectable/injectable.dart';

/// Small abstraction over the platform keychain / keystore so the token store
/// can be unit-tested without a plugin channel.
abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

/// Production implementation backed by OS keychain (macOS/iOS/Windows/Linux).
@LazySingleton(as: SecureKeyValueStore)
class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Injectable module exposing the plugin instance to the DI container.
@module
abstract class AuthSecureStorageModule {
  @lazySingleton
  FlutterSecureStorage get flutterSecureStorage =>
      const FlutterSecureStorage(
        // Legacy keychain avoids requiring keychain-access-groups provisioning
        // on macOS (see flutter_secure_storage_darwin README).
        mOptions: MacOsOptions(usesDataProtectionKeychain: false),
      );
}
