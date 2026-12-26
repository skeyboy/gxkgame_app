import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/presentation/pages/game_detail_page.dart';
import 'package:gxk_module_game/src/presentation/pages/game_list_page.dart';
import 'package:gxk_module_game/src/presentation/pages/hot_rank_page.dart';
import 'package:gxk_module_game/src/presentation/pages/search_page.dart';

part 'game_module_router.gr.dart';

/// Module-local router: routes are declared next to the pages they own and
/// merged into the app root router through [AppModule.routes].
///
/// `/search` is a distinct top-level path, while `/games/hot` is declared
/// before `/games/:articleId` so "hot" is not captured as an article id.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class GameModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: SearchRoute.page, path: AppRoutePaths.search),
    AutoRoute(page: GameListRoute.page, path: AppRoutePaths.gameList),
    AutoRoute(page: HotRankRoute.page, path: AppRoutePaths.hotRank),
    AutoRoute(page: GameDetailRoute.page, path: AppRoutePaths.gameDetail),
  ];
}
