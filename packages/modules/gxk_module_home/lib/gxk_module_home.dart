/// Home feature module.
///
/// Consumes contracts only (GameRepository, AuthRepository, GameNavigator,
/// AuthNavigator) — it has no dependency on any other feature module.
library;

export 'src/di/module_injection.module.dart' show GxkModuleHomePackageModule;
export 'src/gxk_module_home.dart';
