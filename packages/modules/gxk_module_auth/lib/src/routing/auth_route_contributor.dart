import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the auth module.
class AuthRouteContributor implements RouteContributor {
  const AuthRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.login,
          buildInvoker: (RouteServiceLocator locator) {
            final AuthNavigator navigator = locator.get<AuthNavigator>();
            return (RouteArgs args) => navigator.openLogin();
          },
          metadata: const RouteMetadata(moduleId: 'auth'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.register,
          buildInvoker: (RouteServiceLocator locator) {
            final AuthNavigator navigator = locator.get<AuthNavigator>();
            return (RouteArgs args) => navigator.openRegister();
          },
          metadata: const RouteMetadata(moduleId: 'auth'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.forgotPassword,
          buildInvoker: (RouteServiceLocator locator) {
            final AuthNavigator navigator = locator.get<AuthNavigator>();
            return (RouteArgs args) => navigator.openForgotPassword();
          },
          metadata: const RouteMetadata(moduleId: 'auth'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.meProfile,
          buildInvoker: (RouteServiceLocator locator) {
            final AuthNavigator navigator = locator.get<AuthNavigator>();
            return (RouteArgs args) => navigator.openProfile();
          },
          metadata: const RouteMetadata(
            moduleId: 'auth',
            requiresAuth: true,
            externalDeepLink: false,
          ),
        ),
      ];
}
