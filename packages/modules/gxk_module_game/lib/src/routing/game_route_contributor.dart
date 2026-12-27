import 'package:gxk_contracts/gxk_contracts.dart';

/// URL contracts contributed by the game module.
///
/// Static `/games/hot` and `/games` patterns share the registry with
/// `/games/:articleId`; specificity sorting guarantees they never get
/// captured as an article id.
class GameRouteContributor implements RouteContributor {
  const GameRouteContributor();

  @override
  List<RouteUrlSpec> get routeSpecs => <RouteUrlSpec>[
        RouteUrlSpec(
          pattern: AppRoutePaths.search,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'keyword',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final GameNavigator navigator = locator.get<GameNavigator>();
            return (RouteArgs args) =>
                navigator.openSearch(keyword: args.getOrNull<String>('keyword'));
          },
          metadata: const RouteMetadata(moduleId: 'game'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.gameList,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'keyword',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
            RouteParamSpec<String>(
              name: 'cateId',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final GameNavigator navigator = locator.get<GameNavigator>();
            return (RouteArgs args) => navigator.openGameList(
              keyword: args.getOrNull<String>('keyword'),
              categoryId: args.getOrNull<String>('cateId'),
            );
          },
          metadata: const RouteMetadata(moduleId: 'game'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.hotRank,
          buildInvoker: (RouteServiceLocator locator) {
            final GameNavigator navigator = locator.get<GameNavigator>();
            return (RouteArgs args) => navigator.openHotRank();
          },
          metadata: const RouteMetadata(moduleId: 'game'),
        ),
        RouteUrlSpec(
          pattern: AppRoutePaths.gameDetail,
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'articleId',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
          ],
          buildInvoker: (RouteServiceLocator locator) {
            final GameNavigator navigator = locator.get<GameNavigator>();
            return (RouteArgs args) => navigator.openGameDetail(args.get<String>('articleId'));
          },
          metadata: const RouteMetadata(moduleId: 'game'),
        ),
      ];
}
