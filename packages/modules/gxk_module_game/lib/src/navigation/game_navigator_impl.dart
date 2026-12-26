import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_game/src/router/game_module_router.dart';
import 'package:injectable/injectable.dart';

/// [GameNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// The router instance is registered by the app bootstrap; resolution is lazy
/// so there is no construction cycle with the router itself.
@Singleton(as: GameNavigator)
class GameNavigatorImpl implements GameNavigator {
  GameNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openGameList({String? keyword, String? categoryId}) async {
    await _router.push<void>(GameListRoute(keyword: keyword, categoryId: categoryId));
  }

  @override
  Future<void> openGameDetail(String articleId) async {
    await _router.push<void>(GameDetailRoute(articleId: articleId));
  }

  @override
  Future<void> openHotRank() async {
    await _router.push<void>(HotRankRoute());
  }

  @override
  Future<void> openSearch({String? keyword}) async {
    await _router.push<void>(SearchRoute(keyword: keyword));
  }
}
