import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_auth/src/presentation/pages/forgot_password_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/login_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/profile_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/register_page.dart';

part 'auth_module_router.gr.dart';

/// Module-local router for the auth feature.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AuthModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: LoginRoute.page, path: AppRoutePaths.login),
    AutoRoute(page: RegisterRoute.page, path: AppRoutePaths.register),
    AutoRoute(page: ForgotPasswordRoute.page, path: AppRoutePaths.forgotPassword),
    AutoRoute(page: ProfileRoute.page, path: AppRoutePaths.meProfile),
  ];
}
