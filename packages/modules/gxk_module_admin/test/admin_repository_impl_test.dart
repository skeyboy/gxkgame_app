import 'package:gxk_core/gxk_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../lib/src/data/admin_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

import 'admin_test_helpers.dart';

void main() {
  late FakeAdminRemoteSource source;
  late AdminRepositoryImpl repository;

  setUp(() {
    source = FakeAdminRemoteSource();
    repository = AdminRepositoryImpl(source);
  });

  test('fetchGames maps summaries and clamps pageSize', () async {
    source.gameList = GameListEnvelopeDto(
      code: 0,
      data: GameListPageDto(
        list: <GameSummaryDto>[
          GameSummaryDto(
            articleId: 'a1',
            title: '示例游戏',
            categoryName: '动作',
            imglink: 'https://img.example/a.png',
            publishDate: '12/24/2026 20:25:26',
            code: 'unzip123',
            isAdult: true,
          ),
        ],
        currentPage: 1,
        pageSize: 20,
        totalCount: 1,
        totalPages: 1,
      ),
    );

    final GameListResult result = await repository.fetchGames(
      const GameListQuery(page: 1, pageSize: 50, keyword: '示例'),
    );

    expect(result.items, hasLength(1));
    expect(result.items.first.articleId, 'a1');
    expect(result.items.first.title, '示例游戏');
    expect(result.items.first.code, 'unzip123');
    expect(result.items.first.isAdult, isTrue);
    expect(result.totalCount, 1);
    expect(source.calls, contains('fetchGameList:1:示例:null:null'));
  });

  test('read endpoints degrade to empty results on transport failure', () async {
    source.error = const AppFailure.network();

    expect(await repository.fetchGames(const GameListQuery()), isA<GameListResult>());
    expect((await repository.fetchGames(const GameListQuery())).items, isEmpty);
    expect((await repository.fetchDrafts(const GameListQuery())).items, isEmpty);
    expect((await repository.fetchRecycleBin(const GameListQuery())).items, isEmpty);
    expect(await repository.fetchStatistics(days: 30), const AdminStatistics());
    expect(await repository.fetchUsers(), isEmpty);
    expect(await repository.fetchDevices(), isEmpty);
    expect(await repository.fetchOrders(), isEmpty);
    expect(await repository.fetchActivationCodes(), isEmpty);
    expect(await repository.fetchNotesForAudit(), isEmpty);
    expect(await repository.fetchTopics(), isEmpty);
  });

  test('statistics, users, devices, orders and activation codes map to domain models', () async {
    source.statistics = ActivityStatisticsEnvelopeDto(
      data: ActivityStatisticsDto(
        checkinUsers: '12',
        lotteryCount: 7,
        registerUsers: '4',
        downloadCount: 90,
        dailyCheckins: <int>[1, 2, 3],
        dailyDownloads: <int>[4, 5, 6],
      ),
    );
    source.users = ActivityUsersEnvelopeDto(
      data: <ActivityUserDto>[
        ActivityUserDto(
          id: 'u1',
          name: 'admin',
          email: 'admin@example.com',
          isPermanent: true,
          isAdmin: true,
          expTime: '12/31/2099 00:00:00',
        ),
      ],
    );
    source.deviceData = <Map<String, dynamic>>[
      <String, dynamic>{
        'deviceId': 'd1',
        'clientVersion': '1.2.3',
        'online': true,
        'lastHeartbeat': '2026-12-27T10:00:00',
      },
    ];
    source.paidList = PaidListEnvelopeDto(
      data: <PaymentOrderDto>[
        PaymentOrderDto(
          outTradeNo: 'o1',
          orderType: 'member',
          articleTitle: '月卡',
          amount: '8.00',
          status: 'paid',
          paidAt: '2026-12-27T10:00:00',
        ),
      ],
    );
    source.activationCodes = ActivationCodeEnvelopeDto(
      data: <ActivationCodeDto>[
        ActivationCodeDto(code: 'CODE1', days: 30, used: true, usedBy: 'u1', usedAt: '2026-12-27'),
      ],
    );

    final AdminStatistics stats = await repository.fetchStatistics(days: 7);
    expect(stats.checkinUsers, 12);
    expect(stats.downloadCount, 90);
    expect(stats.dailyDownloads, <int>[4, 5, 6]);

    final List<AdminUser> users = await repository.fetchUsers(keyword: 'admin');
    expect(users.single.isAdmin, isTrue);
    expect(users.single.isPermanent, isTrue);
    expect(users.single.vipExpireDate?.year, 2099);

    final List<AdminDevice> devices = await repository.fetchDevices();
    expect(devices.single.deviceId, 'd1');
    expect(devices.single.online, isTrue);

    final List<AdminOrder> orders = await repository.fetchOrders(type: 'member');
    expect(orders.single.orderId, 'o1');
    expect(orders.single.amount, 8.0);

    final List<AdminActivationCode> codes = await repository.fetchActivationCodes();
    expect(codes.single.code, 'CODE1');
    expect(codes.single.used, isTrue);
    expect(codes.single.usedBy, 'u1');
  });

  test('notes audit and topics map DTOs', () async {
    source.notes = AdminNoteListEnvelopeDto(
      data: <AdminNoteDto>[AdminNoteDto(noteId: 'n1', content: '求资源', visible: false, type: 1)],
    );
    source.topics = GameTopicListEnvelopeDto(
      data: <GameTopicDto>[
        GameTopicDto(topicKey: 'hot', topicName: '热门', sort: 2, articleCount: 3),
      ],
    );

    final List<AdminNote> notes = await repository.fetchNotesForAudit(keyword: '资源');
    expect(notes.single.noteId, 'n1');
    expect(notes.single.visible, isFalse);

    final List<GameTopic> topics = await repository.fetchTopics();
    expect(topics.single.topicKey, 'hot');
    expect(topics.single.articleCount, 3);
  });

  test('generateCodes validates bounds and maps generated codes', () async {
    await expectLater(repository.generateCodes(days: 3, count: 0), throwsA(isA<AppFailure>()));
    await expectLater(repository.generateCodes(days: 3, count: 10001), throwsA(isA<AppFailure>()));

    source.activationCodes = ActivationCodeEnvelopeDto(
      data: <ActivationCodeDto>[ActivationCodeDto(code: 'GEN1', days: 7)],
    );
    final List<AdminActivationCode> generated = await repository.generateCodes(days: 7, count: 10);
    expect(generated.single.days, 7);
    expect(source.calls, contains('generateCodes:7:10'));
  });

  test('write failures normalize 401/403 and business codes into AppFailure', () async {
    source.ack = const ApiAckDto(code: 401, message: 'token expired');
    await expectLater(
      repository.saveGame(<String, dynamic>{'title': 'x'}),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.isUnauthorized, 'unauthorized', isTrue)),
    );

    source.ack = const ApiAckDto(code: 403, message: '无权限');
    await expectLater(
      repository.syncGame('a1'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.code, 'code', 403)),
    );

    source.patch = const AdminPatchEnvelopeDto(code: 1, message: '发布失败');
    await expectLater(
      repository.publishDraft('a1'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.message, 'message', '发布失败')),
    );
  });

  test('patch sources dispatch to the expected endpoints', () async {
    source.patch = AdminPatchEnvelopeDto(
      data: AdminPatchResultDto(success: 5, failed: 1, message: 'ok'),
    );
    final PatchResult shark = await repository.runPatch('shark');
    expect(shark.success, 5);
    expect(shark.failed, 1);
    expect(source.calls, contains('updateData:shark'));

    await repository.runPatch('xdgame');
    expect(source.calls, contains('updateData:xdgame'));

    await repository.runPatch('xdgame-port');
    expect(source.calls, contains('updateSwitchData:xdgame-port'));

    await repository.clearPatchCache();
    expect(source.calls, contains('adminAction:patch:clear-cache'));
  });

  test('topic and note audit writes forward canonical payloads', () async {
    await repository.saveTopic(topicKey: 'hot', topicName: '热门', sort: 3);
    await repository.deleteTopic('hot');
    await repository.addTopicArticle('hot', 'a1');
    await repository.removeTopicArticle('hot', 'a1');
    await repository.setNoteVisible('n1', true);

    expect(source.calls, contains('saveTopic:hot:3'));
    expect(source.calls, contains('deleteTopic:hot'));
    expect(source.calls, contains('addTopicArticle:hot:a1'));
    expect(source.calls, contains('removeTopicArticle:hot:a1'));
    expect(source.calls, contains('updateNote:n1:true'));
  });

  test('publishAllDrafts publishes each draft returned by the API', () async {
    source.draftList = GameListEnvelopeDto(
      data: GameListPageDto(
        list: <GameSummaryDto>[
          const GameSummaryDto(articleId: 'd1'),
          const GameSummaryDto(articleId: 'd2'),
        ],
        totalPages: 1,
      ),
    );
    await repository.publishAllDrafts();
    expect(source.calls, contains('saveDeleted:d1:draft'));
    expect(source.calls, contains('saveDeleted:d2:draft'));
  });
}
