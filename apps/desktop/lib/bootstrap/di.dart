import 'package:get_it/get_it.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_admin/gxk_module_admin.dart';
import 'package:gxk_module_auth/gxk_module_auth.dart';
import 'package:gxk_module_community/gxk_module_community.dart';
import 'package:gxk_module_discovery/gxk_module_discovery.dart';
import 'package:gxk_module_game/gxk_module_game.dart';
import 'package:gxk_module_home/gxk_module_home.dart';
import 'package:gxk_module_membership/gxk_module_membership.dart';
import 'package:gxk_module_system/gxk_module_system.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

import 'di.config.dart';

/// Composition root of the desktop app.
///
/// Every workspace package ships a `MicroPackageModule`; the app only decides
/// the order in which they are loaded: core → database → network → all eight
/// feature modules (including the desktop-only admin console).
@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: false,
  asExtension: true,
  externalPackageModulesBefore: <ExternalModule>[
    ExternalModule(GxkCorePackageModule),
    ExternalModule(GxkDatabasePackageModule),
    ExternalModule(GxkNetworkPackageModule),
    ExternalModule(GxkModuleAuthPackageModule),
    ExternalModule(GxkModuleGamePackageModule),
    ExternalModule(GxkModuleDiscoveryPackageModule),
    ExternalModule(GxkModuleCommunityPackageModule),
    ExternalModule(GxkModuleMembershipPackageModule),
    ExternalModule(GxkModuleHomePackageModule),
    ExternalModule(GxkModuleSystemPackageModule),
    ExternalModule(GxkModuleAdminPackageModule),
  ],
)
Future<void> configureDependencies() => GetIt.I.init();
