/// Shared kernel for the gxkgame workspace.
///
/// Pure Dart (no Flutter dependency): crypto primitives, auth token contract,
/// failure model and paging helper used by every other package.
library;

export 'src/auth/auth_token_store.dart';
export 'src/crypto/field_cipher.dart';
export 'src/di/core_module.module.dart' show GxkCorePackageModule;
export 'src/crypto/field_crypto_spec.dart';
export 'src/result/app_failure.dart';
export 'src/result/paged_result.dart';
export 'src/util/gxk_date_parser.dart';
