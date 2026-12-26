/// Public contracts shared by all modules.
///
/// Feature modules implement the repository interfaces and register them in the
/// DI container; consumers (pages, other modules) only depend on this package.
library;

export 'src/models/auth_models.dart';
export 'src/models/game_models.dart';
export 'src/module/app_module.dart';
export 'src/navigation/app_navigators.dart';
export 'src/navigation/app_route_paths.dart';
export 'src/repositories/auth_repository.dart';
export 'src/repositories/game_repository.dart';
