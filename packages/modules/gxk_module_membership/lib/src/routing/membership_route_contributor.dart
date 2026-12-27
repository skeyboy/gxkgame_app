import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the membership module.
///
/// Personal pages and paid/activity entries require a signed-in session; the
/// external router redirects to login before the invoker runs.
class MembershipRouteContributor implements RouteContributor {
  const MembershipRouteContributor();

  static const RouteMetadata _memberMetadata = RouteMetadata(
    moduleId: 'membership',
    requiresAuth: true,
  );

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.me,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openMe();
          },
          metadata: const RouteMetadata(moduleId: 'membership'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.meFavorites,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openFavorites();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.meDownloads,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openDownloads();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.meOrders,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openOrders();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.membershipCheckin,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openCheckin();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.membershipLottery,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openLottery();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.membershipLimitedLottery,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openLimitedLottery();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.membershipActivate,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openActivate();
          },
          metadata: _memberMetadata,
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.membershipSupport,
          buildInvoker: (RouteServiceLocator locator) {
            final MembershipNavigator navigator = locator.get<MembershipNavigator>();
            return (RouteArgs args) => navigator.openSupport();
          },
          metadata: _memberMetadata,
        ),
      ];
}
