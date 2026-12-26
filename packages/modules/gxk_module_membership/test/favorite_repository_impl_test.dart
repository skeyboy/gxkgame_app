import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/favorite_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeInteractionApi implements InteractionApi {
  _FakeInteractionApi({
    this.favList = const FavoriteListEnvelopeDto(),
    this.favAck = const ApiAckDto(),
    this.favError,
    this.logError,
  });

  final FavoriteListEnvelopeDto favList;
  final ApiAckDto favAck;
  final AppFailure? favError;
  final AppFailure? logError;
  UserFavRequestDto? lastFav;
  SaveDownloadLogRequestDto? lastLog;
  int favListCalls = 0;
  int favCalls = 0;
  int logCalls = 0;

  @override
  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize}) async {
    favListCalls++;
    if (favError != null) throw favError!;
    return favList;
  }

  @override
  Future<ApiAckDto> userFav(UserFavRequestDto body) async {
    favCalls++;
    lastFav = body;
    if (favError != null) throw favError!;
    return favAck;
  }

  @override
  Future<ApiAckDto> saveDownloadLog(SaveDownloadLogRequestDto body) async {
    logCalls++;
    lastLog = body;
    if (logError != null) throw logError!;
    return const ApiAckDto();
  }

  @override
  Future<ApiAckDto> saveNote(SaveNoteRequestDto body) => throw UnimplementedError();

  @override
  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body) => throw UnimplementedError();

  @override
  Future<FetchLinkEnvelopeDto> fetchUrl({required String url, String? articleId, int? type}) =>
      throw UnimplementedError();

  @override
  Future<FetchLinkEnvelopeDto> fetchPanLink({required String url, String? articleId}) =>
      throw UnimplementedError();

  @override
  Future<GamePurchasedEnvelopeDto> isGamePurchased({required String articleId}) =>
      throw UnimplementedError();

  @override
  Future<UserInfoEnvelopeDto> fetchUserInfo(String id) => throw UnimplementedError();

  @override
  Future<ApiAckDto> saveUser(SaveUserRequestDto body) => throw UnimplementedError();
}

void main() {
  late GxkDatabase database;

  setUp(() {
    database = GxkDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('fetchFavorites caches remote list and falls back to FavoriteDao offline', () async {
    final _FakeInteractionApi api = _FakeInteractionApi(
      favList: const FavoriteListEnvelopeDto(
        data: <FavoriteItemDto>[
          FavoriteItemDto(
            articleId: 'a1',
            title: '黑神话：悟空',
            categoryName: '动作游戏',
            addTime: '12/24/2026 20:25:26',
          ),
        ],
      ),
    );
    final FavoriteRepositoryImpl online = FavoriteRepositoryImpl(
      api,
      database.favoriteDao,
      database.gameCacheDao,
    );

    final List<FavoriteItem> items = await online.fetchFavorites();
    expect(items.single.articleId, 'a1');
    expect(items.single.title, '黑神话：悟空');
    expect((await database.favoriteDao.find('a1'))?.title, '黑神话：悟空');

    final FavoriteRepositoryImpl offline = FavoriteRepositoryImpl(
      _FakeInteractionApi(favError: const AppFailure.network('offline')),
      database.favoriteDao,
      database.gameCacheDao,
    );
    final List<FavoriteItem> cached = await offline.fetchFavorites();
    expect(cached.single.articleId, 'a1');
    expect(cached.single.categoryName, '动作游戏');
  });

  test(
    'toggleFavorite syncs local cache on offline writes and propagates business errors',
    () async {
      final _FakeInteractionApi offlineApi = _FakeInteractionApi(
        favError: const AppFailure.network('offline'),
      );
      final FavoriteRepositoryImpl offline = FavoriteRepositoryImpl(
        offlineApi,
        database.favoriteDao,
        database.gameCacheDao,
      );

      await offline.toggleFavorite('a2', true);
      expect((await database.favoriteDao.find('a2'))?.articleId, 'a2');
      expect(offlineApi.favCalls, 1);

      await offline.toggleFavorite('a2', false);
      expect(await database.favoriteDao.find('a2'), isNull);
      expect(offlineApi.lastFav?.isFav, isFalse);

      final FavoriteRepositoryImpl failing = FavoriteRepositoryImpl(
        _FakeInteractionApi(favAck: const ApiAckDto(code: 403, message: '无权限')),
        database.favoriteDao,
        database.gameCacheDao,
      );
      await expectLater(
        failing.toggleFavorite('a3', true),
        throwsA(isA<AppFailure>().having((AppFailure e) => e.message, 'message', '无权限')),
      );
      expect(await database.favoriteDao.find('a3'), isNotNull);

      final FavoriteRepositoryImpl unauthorized = FavoriteRepositoryImpl(
        _FakeInteractionApi(favError: const AppFailure.unauthorized()),
        database.favoriteDao,
        database.gameCacheDao,
      );
      await expectLater(
        unauthorized.toggleFavorite('a4', true),
        throwsA(
          isA<AppFailure>().having((AppFailure e) => e.isUnauthorized, 'unauthorized', isTrue),
        ),
      );
    },
  );

  test('saveDownloadLog mirrors to local logs and fetchDownloadLogs returns them', () async {
    final _FakeInteractionApi api = _FakeInteractionApi();
    final FavoriteRepositoryImpl online = FavoriteRepositoryImpl(
      api,
      database.favoriteDao,
      database.gameCacheDao,
    );

    await online.saveDownloadLog(articleId: 'a9', action: 'download', downloadType: 'quark');
    expect(api.lastLog?.articleId, 'a9');
    expect(api.lastLog?.downloadType, 'quark');

    final List<DownloadRecord> logs = await online.fetchDownloadLogs();
    expect(logs.single.articleId, 'a9');
    expect(logs.single.action, 'download');

    final FavoriteRepositoryImpl offline = FavoriteRepositoryImpl(
      _FakeInteractionApi(logError: const AppFailure.network('offline')),
      database.favoriteDao,
      database.gameCacheDao,
    );
    await offline.saveDownloadLog(articleId: 'a10', action: 'view');
    expect((await offline.fetchDownloadLogs()).length, 2);
  });
}
