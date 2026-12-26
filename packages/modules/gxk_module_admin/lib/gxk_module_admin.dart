/// Desktop-only administration feature module.
///
/// Public surface: the module descriptor, its router, canonical admin route
/// paths and the [AdminNavigator] contract implemented by this module. Pages,
/// repository, remote source and DTO mappers stay internal.
library;

export 'src/di/module_injection.module.dart' show GxkModuleAdminPackageModule;
export 'src/gxk_module_admin.dart';
export 'src/navigation/admin_navigator.dart';
export 'src/router/admin_route_paths.dart';
