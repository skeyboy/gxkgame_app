import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/presentation/pages/discover_shell_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/music_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/rank_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/recommend_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/topic_articles_page.dart';
import 'package:gxk_module_discovery/src/presentation/pages/topics_page.dart';

part 'discovery_module_router.gr.dart';

/// Module-local router: routes are declared next to the pages they own and
/// merged into the app root router through [AppModule.routes].
///
/// All static paths are declared before `/discover/topics/:topicKey` so
/// `/discover/topics` is not captured as a topic key.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class DiscoveryModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: DiscoverShellRoute.page, path: AppRoutePaths.discover),
    AutoRoute(page: DiscoverRankRoute.page, path: AppRoutePaths.discoverRank),
    AutoRoute(page: DiscoverRecommendRoute.page, path: AppRoutePaths.discoverRecommend),
    AutoRoute(page: DiscoverTopicsRoute.page, path: AppRoutePaths.discoverTopics),
    AutoRoute(page: DiscoverMusicRoute.page, path: AppRoutePaths.discoverMusic),
    AutoRoute(page: DiscoverTopicArticlesRoute.page, path: AppRoutePaths.discoverTopic),
  ];
}
