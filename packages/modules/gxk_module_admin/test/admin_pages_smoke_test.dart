import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

import 'admin_test_helpers.dart';
import '../lib/src/data/admin_console_models.dart';
import '../lib/src/data/admin_console_service.dart';
import '../lib/src/presentation/pages/admin_activation_generate_page.dart';
import '../lib/src/presentation/pages/admin_drafts_page.dart';
import '../lib/src/presentation/pages/admin_games_page.dart';
import '../lib/src/presentation/pages/admin_note_audit_page.dart';
import '../lib/src/presentation/pages/admin_patch_page.dart';
import '../lib/src/presentation/pages/admin_statistics_page.dart';
import '../lib/src/presentation/pages/admin_topic_manage_page.dart';
import '../lib/src/presentation/state/admin_providers.dart';

class _FakeConsoleService extends AdminConsoleService {
  _FakeConsoleService() : super(FakeAdminRemoteSource());

  @override
  Future<List<AdminFavoriteRow>> fetchFavorites({String? keyword}) async =>
      const <AdminFavoriteRow>[];

  @override
  Future<List<AdminDownloadRow>> fetchDownloads({String? keyword}) async =>
      const <AdminDownloadRow>[];

  @override
  Future<AdminArticleForm> fetchArticleForm(String? articleId) async =>
      AdminArticleForm(articleId: articleId ?? '');

  @override
  Future<AdminPanLinkParseResult> resolvePanLink(String raw, {String? articleId}) async =>
      AdminPanLinkParseResult(link: 'https://pan.example/s/abc', extractCode: '1234');
}

Widget _wrap(Widget child, FakeAdminRepository repository) => ProviderScope(
  overrides: [
    adminAuthRepositoryProvider.overrideWithValue(FakeAuthRepository(sessionOf(isAdmin: true))),
    adminRepositoryProvider.overrideWithValue(repository),
    adminConsoleServiceProvider.overrideWithValue(_FakeConsoleService()),
  ],
  child: MaterialApp(home: child),
);

void _desktopView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('AdminGamesPage renders games and triggers single sync', (WidgetTester tester) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository()
      ..games = const GameListResult(
        items: <GameSummary>[
          GameSummary(articleId: 'a1', title: '示例游戏 A', categoryName: '动作'),
          GameSummary(articleId: 'a2', title: '示例游戏 B', categoryName: '角色'),
        ],
        page: 1,
        pageSize: 20,
        totalCount: 2,
        totalPages: 1,
      );
    await tester.pumpWidget(_wrap(const AdminGamesPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('游戏列表管理'), findsOneWidget);
    expect(find.text('示例游戏 A'), findsOneWidget);
    expect(find.text('示例游戏 B'), findsOneWidget);
    expect(find.text('添加文章'), findsOneWidget);

    await tester.tap(find.text('同步').first);
    await tester.pumpAndSettle();
    expect(repository.calls, contains('syncGame:a1'));
  });

  testWidgets('AdminDraftsPage publishes a draft', (WidgetTester tester) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository()
      ..drafts = const GameListResult(
        items: <GameSummary>[GameSummary(articleId: 'd1', title: '草稿一')],
        totalCount: 1,
        totalPages: 1,
      );
    await tester.pumpWidget(_wrap(const AdminDraftsPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('预发布列表'), findsOneWidget);
    expect(find.text('草稿一'), findsOneWidget);
    await tester.tap(find.text('发布').first);
    await tester.pumpAndSettle();
    expect(repository.calls, contains('publishDraft:d1'));
  });

  testWidgets('AdminNoteAuditPage approves a note', (WidgetTester tester) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository()
      ..notes = const <AdminNote>[AdminNote(noteId: 'n1', content: '求一个资源', visible: false)];
    await tester.pumpWidget(_wrap(const AdminNoteAuditPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('求一个资源'), findsOneWidget);
    await tester.tap(find.text('通过'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('setNoteVisible:n1:true'));
  });

  testWidgets('AdminActivationGeneratePage generates codes for 3 days', (
    WidgetTester tester,
  ) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository();
    await tester.pumpWidget(_wrap(const AdminActivationGeneratePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('批量生成激活码'), findsOneWidget);
    expect(find.text('3 天会员激活码'), findsOneWidget);
    expect(find.text('30 天会员激活码'), findsOneWidget);
    await tester.tap(find.text('生成').first);
    await tester.pumpAndSettle();
    expect(repository.calls, contains('generateCodes:3:10'));
  });

  testWidgets('AdminStatisticsPage shows selectable day ranges and counters', (
    WidgetTester tester,
  ) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository()
      ..statistics = const AdminStatistics(
        checkinUsers: 42,
        lotteryCount: 9,
        registerUsers: 7,
        downloadCount: 88,
        dailyCheckins: <int>[1, 2, 3],
        dailyDownloads: <int>[4, 5, 6],
      );
    await tester.pumpWidget(_wrap(const AdminStatisticsPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('42'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    await tester.tap(find.text('30 天'));
    await tester.pumpAndSettle();
    expect(repository.calls, contains('fetchStatistics:30'));
  });

  testWidgets('AdminPatchPage dispatches the shark data source', (WidgetTester tester) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository();
    await tester.pumpWidget(_wrap(const AdminPatchPage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('沙克数据源'), findsOneWidget);
    expect(find.text('xdgame 移植'), findsOneWidget);
    await tester.tap(find.text('开始采集').first);
    await tester.pumpAndSettle();
    expect(repository.calls, contains('runPatch:shark'));
  });

  testWidgets('AdminTopicManagePage renders topics', (WidgetTester tester) async {
    _desktopView(tester);
    final FakeAdminRepository repository = FakeAdminRepository()
      ..topics = const <GameTopic>[
        GameTopic(topicKey: 'hot', topicName: '本周热门', sort: 1, articleCount: 5),
      ];
    await tester.pumpWidget(_wrap(const AdminTopicManagePage(), repository));
    await tester.pumpAndSettle();

    expect(find.text('专题管理'), findsWidgets);
    expect(find.text('本周热门'), findsOneWidget);
    expect(find.text('hot'), findsOneWidget);
  });
}
