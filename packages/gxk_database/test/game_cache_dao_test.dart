import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_database/gxk_database.dart';

void main() {
  late GxkDatabase db;
  late GameCacheDao dao;

  setUp(() {
    db = GxkDatabase(NativeDatabase.memory());
    dao = db.gameCacheDao;
  });

  tearDown(() async {
    await db.close();
  });

  test('summary upsert preserves detail columns on later summary refresh', () async {
    final DateTime t0 = DateTime(2026, 12, 25, 10);
    final DateTime t1 = DateTime(2026, 12, 26, 10);

    await dao.upsertDetail(GameCacheRecord(
      articleId: 'a1',
      title: 'Game One',
      code: 'gxkg',
      contentsHtml: '<div>detail</div>',
      author: 'xdgame',
      cachedAt: t0,
      detailCachedAt: t0,
    ));

    await dao.upsertSummary(GameCacheRecord(
      articleId: 'a1',
      title: 'Game One v2',
      code: 'gxkg',
      cachedAt: t1,
    ));

    final GameCacheRecord? row = await dao.findGame('a1');
    expect(row != null, isTrue);
    expect(row!.title, 'Game One v2');
    expect(row.cachedAt, t1);
    expect(row.contentsHtml, '<div>detail</div>');
    expect(row.author, 'xdgame');
    expect(row.detailCachedAt, t0);
    expect(row.hasDetail, isTrue);
  });

  test('recentGames / searchGames / logs / searches respect ordering and limits', () async {
    final DateTime base = DateTime(2026, 12, 25, 10);
    await dao.upsertSummaries(<GameCacheRecord>[
      GameCacheRecord(articleId: 'a1', title: '黑神话 悟空', cachedAt: base),
      GameCacheRecord(articleId: 'a2', title: 'Alpha Quest', cachedAt: base.add(const Duration(minutes: 1))),
      GameCacheRecord(articleId: 'a3', title: 'Beta Runner', cachedAt: base.add(const Duration(minutes: 2))),
    ]);
    await dao.logEvent(articleId: 'a1', title: '黑神话 悟空', action: 'detail');
    await dao.saveSearch('黑神话');
    await dao.saveSearch('Alpha');

    final List<GameCacheRecord> recent = await dao.recentGames(limit: 2);
    expect(recent.map((GameCacheRecord g) => g.articleId), <String>['a3', 'a2']);

    final List<GameCacheRecord> found = await dao.searchGames('黑神话');
    expect(found.single.articleId, 'a1');

    expect((await dao.recentLogs()).single.action, 'detail');
    expect((await dao.recentSearches()).length, 2);
    expect(await dao.countGames(), 3);

    await dao.clearGames();
    expect(await dao.countGames(), 0);
  });
}
