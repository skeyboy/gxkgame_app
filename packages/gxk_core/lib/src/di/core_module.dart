import 'package:injectable/injectable.dart';

import '../crypto/field_crypto_spec.dart';

/// Micro-package entry point: `injectable_generator` turns this into
/// `GxkCorePackageModule`, consumed by the apps' `@InjectableInit`.
@InjectableInit.microPackage()
void initCorePackage() {}

/// Shared providers of the core kernel (injectable 3 resolves `@module`
/// classes, not top-level functions).
@module
abstract class GxkCoreModule {
  @lazySingleton
  FieldCryptoSpec get fieldCryptoSpec => FieldCryptoSpec.gxkgame;
}
