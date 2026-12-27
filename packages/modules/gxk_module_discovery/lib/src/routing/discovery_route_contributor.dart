import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the discovery module.
class DiscoveryRouteContributor implements RouteContributor {
  const DiscoveryRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.discover,
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openDiscover();
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.discoverRank,
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openRank();
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.discoverRecommend,
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openRecommend();
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.discoverTopics,
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openTopics();
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.discoverTopic,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'topicKey',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openTopic(args.get<String>('topicKey'));
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.discoverMusic,
          buildInvoker: (RouteServiceLocator locator) {
            final DiscoveryNavigator navigator = locator.get<DiscoveryNavigator>();
            return (RouteArgs args) => navigator.openMusic();
          },
          metadata: const RouteMetadata(moduleId: 'discovery'),
        ),
      ];
}
