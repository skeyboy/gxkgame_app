import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_home/src/navigation/home_navigator_impl.dart';
import 'package:gxk_module_home/src/router/home_module_router.dart';

class _RecordingGameNavigator implements GameNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openGameList({String? keyword, String? categoryId}) async =>
      calls.add('list:$keyword');

  @override
  Future<void> openGameDetail(String articleId) async => calls.add('detail:$articleId');

  @override
  Future<void> openHotRank() async => calls.add('hot');

  @override
  Future<void> openSearch({String? keyword}) async => calls.add('search:$keyword');
}

void main() {
  setUp(() async {
    await GetIt.I.reset();
  });

  tearDown(() async {
    await GetIt.I.reset();
  });

  test('toSearch/toDetail delegate to GameNavigator when registered', () async {
    final _RecordingGameNavigator game = _RecordingGameNavigator();
    GetIt.I.registerSingleton<GameNavigator>(game);
    final HomeNavigatorImpl navigator = HomeNavigatorImpl(HomeModuleRouter());

    await navigator.toSearch(keyword: '悟空');
    await navigator.toDetail('100');

    expect(game.calls, <String>['search:悟空', 'detail:100']);
  });

  test('unregistered paths degrade to a no-op without throwing', () async {
    final HomeNavigatorImpl navigator = HomeNavigatorImpl(HomeModuleRouter());

    await navigator.toSearch();
    await navigator.toDetail('100');
    await navigator.toGameBox();
    await navigator.toSupport();
  });
}
