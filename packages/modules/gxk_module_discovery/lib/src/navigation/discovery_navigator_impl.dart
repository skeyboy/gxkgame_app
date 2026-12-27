import 'package:auto_route/auto_route.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_discovery/src/router/discovery_module_router.dart';
import 'package:injectable/injectable.dart';

/// [DiscoveryNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// Opening a game delegates to the [GameNavigator] contract when registered;
/// otherwise it falls back to pushing the canonical game detail path if the
/// root router knows it, and does nothing when the contract/route is absent.
@Singleton(as: DiscoveryNavigator)
class DiscoveryNavigatorImpl implements DiscoveryNavigator {
  DiscoveryNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openDiscover() => _router.push<void>(DiscoverShellRoute());

  @override
  Future<void> openRank() => _router.push<void>(DiscoverRankRoute());

  @override
  Future<void> openRecommend() => _router.push<void>(DiscoverRecommendRoute());

  @override
  Future<void> openTopics() => _router.push<void>(DiscoverTopicsRoute());

  @override
  Future<void> openTopic(String topicKey) async {
    final String key = topicKey.trim();
    if (key.isEmpty) return;
    await _router.push<void>(DiscoverTopicArticlesRoute(topicKey: key));
  }

  @override
  Future<void> openMusic() => _router.push<void>(DiscoverMusicRoute());

  @override
  Future<void> openGame(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) return;
    if (GetIt.I.isRegistered<GameNavigator>()) {
      await GetIt.I<GameNavigator>().openGameDetail(id);
      return;
    }
    final PageRouteInfo? route = _router.buildPageRoute(AppRoutePaths.gameDetailOf(id));
    if (route == null) return;
    await _router.push<void>(route);
  }
}
