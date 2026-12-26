import 'package:gxk_module_membership/src/gxk_module_membership.dart';
import 'package:injectable/injectable.dart';

/// Micro-package entry point -> generates `GxkModuleMembershipPackageModule`.
@InjectableInit.microPackage()
void initMembershipModulePackage() {}

/// Exposes the concrete descriptor in addition to its `AppModule` binding so
/// apps can collect modules by either `GetIt.I<AppModule>()` or
/// `GetIt.I<GxkModuleMembership>()`.
@module
abstract class MembershipModuleInjection {
  @lazySingleton
  GxkModuleMembership get gxkModuleMembership => GxkModuleMembership();
}
