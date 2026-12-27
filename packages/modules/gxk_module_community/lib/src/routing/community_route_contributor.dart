import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the community module.
class CommunityRouteContributor implements RouteContributor {
  const CommunityRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.community,
          buildInvoker: (RouteServiceLocator locator) {
            final CommunityNavigator navigator = locator.get<CommunityNavigator>();
            return (RouteArgs args) => navigator.openCommunity();
          },
          metadata: const RouteMetadata(moduleId: 'community'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.communityNotes,
          buildInvoker: (RouteServiceLocator locator) {
            final CommunityNavigator navigator = locator.get<CommunityNavigator>();
            return (RouteArgs args) => navigator.openNotes();
          },
          metadata: const RouteMetadata(moduleId: 'community'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.communityFaq,
          buildInvoker: (RouteServiceLocator locator) {
            final CommunityNavigator navigator = locator.get<CommunityNavigator>();
            return (RouteArgs args) => navigator.openFaq();
          },
          metadata: const RouteMetadata(moduleId: 'community'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.communityAbout,
          buildInvoker: (RouteServiceLocator locator) {
            final CommunityNavigator navigator = locator.get<CommunityNavigator>();
            return (RouteArgs args) => navigator.openAbout();
          },
          metadata: const RouteMetadata(moduleId: 'community'),
        ),
      ];
}
