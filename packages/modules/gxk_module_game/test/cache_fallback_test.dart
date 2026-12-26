import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_game/src/data/game_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

/// Feeds captured ciphertext fixtures through the real decrypt interceptor
/// and Retrofit DTOs, then simulates a network outage to verify drift fallback.
class _FixtureAdapter implements HttpClientAdapter {
  _FixtureAdapter(this.listBody, this.detailBody);

  final String listBody;
  final String detailBody;
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: const AppFailure.network(),
      );
    }
    final String path = options.uri.path;
    final String body = path.contains('/game/list') ? listBody : detailBody;
    return ResponseBody.fromString(
      body,
      200,
      headers: <String, List<String>>{
        HttpHeaders.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final FieldCipher cipher = FieldCipher(FieldCryptoSpec.gxkgame);
  final String listBody = File('test/fixtures/list_raw.json').readAsStringSync();
  final String detailBody = File('test/fixtures/detail_raw.json').readAsStringSync();

  late _FixtureAdapter adapter;
  late GxkDatabase database;
  late GameRepositoryImpl repository;

  setUp(() {
    adapter = _FixtureAdapter(listBody, detailBody);
    final Dio dio = Dio(BaseOptions(baseUrl: 'https://gxkgame.com/api'))
      ..httpClientAdapter = adapter
      ..interceptors.addAll(<Interceptor>[
        FieldDecryptInterceptor(cipher),
        const GxkErrorInterceptor(),
      ]);
    database = GxkDatabase(NativeDatabase.memory());
    repository = GameRepositoryImpl(GameApi(dio), database.gameCacheDao);
  });

  tearDown(() async {
    await database.close();
  });

  test('list: online decrypted response is cached and served when offline', () async {
    final GameListResult online = await repository.fetchGames(const GameListQuery(page: 1, pageSize: 5));
    expect(online.fromCache, isFalse);
    expect(online.items, isNotEmpty);
    final String firstTitle = online.items.first.title;
    // Captured ciphertext must have been decrypted before DTO mapping.
    expect(firstTitle, isNotEmpty);
    expect(firstTitle, isNot(matches(RegExp(r'^[A-Za-z0-9+/]+={0,2}$'))));
    expect(online.items.any((GameSummary e) => e.title.isNotEmpty), isTrue);

    adapter.offline = true;
    final GameListResult cached = await repository.fetchGames(const GameListQuery(page: 1, pageSize: 5));
    expect(cached.fromCache, isTrue);
    expect(cached.items.first.title, firstTitle);
  });

  test('detail: online decrypted detail is cached and served when offline', () async {
    const String articleId = '93ouaatos4c0';
    final GameDetail online = await repository.fetchGameDetail(articleId);
    expect(online.fromCache, isFalse);
    expect(online.title, contains('黑神话'));
    expect(online.code, 'gxkg');
    expect(online.downLink, contains('pan.baidu.com'));
    expect(online.contentsHtml, contains('<img'));

    adapter.offline = true;
    final GameDetail cached = await repository.fetchGameDetail(articleId);
    expect(cached.fromCache, isTrue);
    expect(cached.title, online.title);
    expect(cached.code, online.code);
    expect(cached.downLink, online.downLink);
    expect(cached.contentsHtml, online.contentsHtml);
  });

  test('search cannot be answered from cache and surfaces AppFailure when offline', () async {
    await repository.fetchGames(const GameListQuery(page: 1, pageSize: 5));
    adapter.offline = true;
    await expectLater(
      repository.fetchGames(const GameListQuery(page: 1, pageSize: 5, keyword: '黑神话')),
      throwsA(isA<AppFailure>()),
    );
  });
}
