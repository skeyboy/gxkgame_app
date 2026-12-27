/// Public contracts shared by all modules.
///
/// Feature modules implement the repository interfaces and register them in the
/// DI container; consumers (pages, other modules) only depend on this package.
library;

export 'src/models/admin_models.dart';
export 'src/models/auth_models.dart';
export 'src/models/catalog_models.dart';
export 'src/models/community_models.dart';
export 'src/models/game_models.dart';
export 'src/models/membership_models.dart';
export 'src/module/app_module.dart';
export 'src/navigation/app_navigators.dart';
export 'src/navigation/app_route_paths.dart';
export 'src/navigation/route_path_resolver.dart';
export 'src/repositories/admin_repository.dart';
export 'src/repositories/auth_repository.dart';
export 'src/repositories/catalog_repository.dart';
export 'src/repositories/community_repository.dart';
export 'src/repositories/discovery_repository.dart';
export 'src/repositories/favorite_repository.dart';
export 'src/repositories/feedback_repository.dart';
export 'src/repositories/game_repository.dart';
export 'src/repositories/membership_repository.dart';
export 'src/repositories/payment_repository.dart';
export 'src/repositories/profile_repository.dart';
export 'src/repositories/system_repository.dart';
export 'src/routing/param_codec.dart';
export 'src/routing/route_auth_guard.dart';
export 'src/routing/route_link_normalizer.dart';
export 'src/routing/route_metadata.dart';
export 'src/routing/route_param_spec.dart';
export 'src/routing/route_resolution.dart';
export 'src/routing/route_url_registry.dart';
export 'src/routing/route_url_spec.dart';
export 'src/routing/session_route_auth_guard.dart';
