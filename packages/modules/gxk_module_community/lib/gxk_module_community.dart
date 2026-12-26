/// Community feature module.
///
/// Public surface: the module descriptor, its router and the micro-package DI
/// module consumed by the apps. Pages, repository and DTO mappers stay internal.
library;

export 'src/di/module_injection.module.dart' show GxkModuleCommunityPackageModule;
export 'src/gxk_module_community.dart';
