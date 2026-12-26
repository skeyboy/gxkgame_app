/// System feature module.
///
/// Public surface: the module descriptor, its router and the micro-package DI
/// module consumed by the apps. Pages, repository and link helpers stay internal.
library;

export 'src/di/module_injection.module.dart' show GxkModuleSystemPackageModule;
export 'src/gxk_module_system.dart';
