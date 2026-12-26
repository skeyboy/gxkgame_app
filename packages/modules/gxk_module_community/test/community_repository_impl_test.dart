import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_community/src/data/community_mapper.dart';
import 'package:gxk_module_community/src/data/community_repository_impl.dart';
import 'package:gxk_module_community/src/data/community_static_data.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeGameApi implements GameApi {
  _FakeGameApi({required this.notes});

  final GameNoteEnvelopeDto notes;
  int? lastPage;
  int? lastPageSize;
  int? lastType;
  int calls = 0;

  @override
  Future<GameNoteEnvelopeDto> fetchNotes({
    required int page,
    required int pageSize,
    int? type,
    String? visible,
  }) async {
    calls++;
    lastPage = page;
    lastPageSize = pageSize;
    lastType = type;
    return notes;
  }

  @override
  Future<GameListEnvelopeDto> fetchGameList({
    required int page,
    required int pageSize,
    String? keyword,
    String? cateId,
    int? type,
  }) => throw UnimplementedError();

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetail(
    String articleId, {
    required String userId,
    required int type,
  }) => throw UnimplementedError();

  @override
  Future<GameDetailEnvelopeDto> fetchGameDetailPlain({required String id}) =>
      throw UnimplementedError();

  @override
  Future<GameStatsEnvelopeDto> fetchStats() => throw UnimplementedError();

  @override
  Future<TodayCountEnvelopeDto> fetchTodayCount() => throw UnimplementedError();

  @override
  Future<GameTopicListEnvelopeDto> fetchTopics() => throw UnimplementedError();
}

class _FakeInteractionApi implements InteractionApi {
  _FakeInteractionApi({this.ack = const ApiAckDto()});

  final ApiAckDto ack;
  SaveNoteRequestDto? lastBody;
  int calls = 0;

  @override
  Future<ApiAckDto> saveNote(SaveNoteRequestDto body) async {
    calls++;
    lastBody = body;
    return ack;
  }

  @override
  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body) => throw UnimplementedError();

  @override
  Future<ApiAckDto> userFav(UserFavRequestDto body) => throw UnimplementedError();

  @override
  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize}) =>
      throw UnimplementedError();

  @override
  Future<ApiAckDto> saveDownloadLog(SaveDownloadLogRequestDto body) => throw UnimplementedError();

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

class _FakeTokenStore implements AuthTokenStore {
  @override
  String? accessToken;

  @override
  bool get hasToken => accessToken != null && accessToken!.isNotEmpty;

  @override
  void saveToken(String token) => accessToken = token;

  @override
  void clearToken() => accessToken = null;

  @override
  Future<void> restore() async {}
}

class _FakeDiscoveryRepository implements DiscoveryRepository {
  _FakeDiscoveryRepository({this.faqs, this.fail = false});

  final List<FaqItem>? faqs;
  final bool fail;
  int calls = 0;

  @override
  Future<List<FaqItem>> fetchFaqs() async {
    calls++;
    if (fail) throw StateError('offline');
    return faqs ?? const <FaqItem>[];
  }

  @override
  Future<List<GameTopic>> fetchTopics() => throw UnimplementedError();

  @override
  Future<List<GameSummary>> fetchTopicArticles(
    String topicKey, {
    int page = 1,
    int pageSize = 20,
  }) => throw UnimplementedError();

  @override
  Future<GameListResult> fetchRecommend(RecommendQuery query, {int page = 1, int pageSize = 20}) =>
      throw UnimplementedError();

  @override
  Future<List<MusicSite>> fetchMusicSites() => throw UnimplementedError();

  @override
  Future<List<BannerItem>> fetchBanners() => throw UnimplementedError();
}

void main() {
  setUp(() => GetIt.I.reset());
  tearDown(() => GetIt.I.reset());

  test('mapCommunityNote parses pin flag, date and webmaster reply', () {
    final CommunityNote? note = mapCommunityNote(
      const GameNoteDto(
        noteId: ' 42 ',
        content: '求生化危机9资源\n站长回复：已收录，请搜索关键词',
        isTop: '1',
        createTime: '12/24/2026 20:25:26',
        userId: ' 7 ',
        isMember: true,
        isPermanent: true,
      ),
    );

    expect(note, isNotNull);
    expect(note!.noteId, '42');
    expect(note.content, '求生化危机9资源');
    expect(note.reply, '已收录，请搜索关键词');
    expect(note.isTop, isTrue);
    expect(note.isMember, isTrue);
    expect(note.isPermanent, isTrue);
    expect(note.userId, '7');
    expect(note.createTime, DateTime(2026, 12, 24, 20, 25, 26));
    expect(mapCommunityNote(const GameNoteDto(content: '   ')), isNull);
    expect(parseCommunityBool('true'), isTrue);
    expect(parseCommunityBool('0'), isFalse);
  });

  test('fetchNotes clamps pagination and sorts pinned notes first', () async {
    final _FakeGameApi api = _FakeGameApi(
      notes: GameNoteEnvelopeDto(
        data: GameNotePageDto(
          list: <GameNoteDto>[
            const GameNoteDto(noteId: '1', content: '普通留言', createTime: '12/26/2026 10:00:00'),
            const GameNoteDto(
              noteId: '2',
              content: '置顶公告',
              isTop: 'true',
              createTime: '12/20/2026 10:00:00',
            ),
            const GameNoteDto(noteId: '3', content: '   '),
          ],
        ),
      ),
    );
    final CommunityRepositoryImpl repo = CommunityRepositoryImpl(api, _FakeInteractionApi());
    final List<CommunityNote> notes = await repo.fetchNotes(page: 0, pageSize: 99, type: 2);

    expect(api.lastPage, 1);
    expect(api.lastPageSize, CommunityRepositoryImpl.maxPageSize);
    expect(api.lastType, 2);
    expect(notes.map((CommunityNote e) => e.noteId), <String>['2', '1']);

    final CommunityRepositoryImpl failing = CommunityRepositoryImpl(
      _FakeGameApi(notes: const GameNoteEnvelopeDto(code: 500)),
      _FakeInteractionApi(),
    );
    expect(await failing.fetchNotes(), isEmpty);
  });

  test('postNote requires login, guards API calls and propagates business ack', () async {
    final _FakeInteractionApi interaction = _FakeInteractionApi();
    final CommunityRepositoryImpl repo = CommunityRepositoryImpl(
      _FakeGameApi(notes: const GameNoteEnvelopeDto()),
      interaction,
    );

    await expectLater(
      repo.postNote('   '),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.business)),
    );
    await expectLater(
      repo.postNote('求资源'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.unauthorized)),
    );
    expect(interaction.calls, 0);

    final _FakeTokenStore store = _FakeTokenStore()..saveToken('jwt');
    GetIt.I.registerSingleton<AuthTokenStore>(store);
    await repo.postNote('  求剑星资源  ', type: 2);
    expect(interaction.calls, 1);
    expect(interaction.lastBody?.content, '求剑星资源');
    expect(interaction.lastBody?.type, 2);

    final CommunityRepositoryImpl failingAck = CommunityRepositoryImpl(
      _FakeGameApi(notes: const GameNoteEnvelopeDto()),
      _FakeInteractionApi(ack: const ApiAckDto(code: 403, message: '内容包含敏感词')),
    );
    await expectLater(
      failingAck.postNote('违规内容'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.message, 'message', '内容包含敏感词')),
    );
  });

  test('fetchFaqs prefers DiscoveryRepository and falls back to 6 bundled FAQs', () async {
    final CommunityRepositoryImpl repo = CommunityRepositoryImpl(
      _FakeGameApi(notes: const GameNoteEnvelopeDto()),
      _FakeInteractionApi(),
    );
    expect(await repo.fetchFaqs(), CommunityStaticData.faqs);
    expect(CommunityStaticData.faqs, hasLength(6));

    final _FakeDiscoveryRepository remote = _FakeDiscoveryRepository(
      faqs: const <FaqItem>[FaqItem(question: '远端 FAQ', answer: '答案', category: '远端')],
    );
    GetIt.I.registerSingleton<DiscoveryRepository>(remote);
    expect((await repo.fetchFaqs()).single.question, '远端 FAQ');
    expect(remote.calls, 1);

    await GetIt.I.reset();
    GetIt.I.registerSingleton<DiscoveryRepository>(_FakeDiscoveryRepository(fail: true));
    final CommunityRepositoryImpl degraded = CommunityRepositoryImpl(
      _FakeGameApi(notes: const GameNoteEnvelopeDto()),
      _FakeInteractionApi(),
    );
    expect(await degraded.fetchFaqs(), CommunityStaticData.faqs);

    await GetIt.I.reset();
    GetIt.I.registerSingleton<DiscoveryRepository>(
      _FakeDiscoveryRepository(faqs: const <FaqItem>[]),
    );
    expect(await degraded.fetchFaqs(), CommunityStaticData.faqs);
  });
}
