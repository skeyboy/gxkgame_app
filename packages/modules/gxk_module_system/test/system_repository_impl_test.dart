import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/data/system_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakePayApi implements PayApi {
  _FakePayApi({required this.envelope, this.fail = false});

  final BoxDownloadLinksEnvelopeDto envelope;
  final bool fail;
  int calls = 0;

  @override
  Future<BoxDownloadLinksEnvelopeDto> fetchBoxDownloadLinks() async {
    calls++;
    if (fail) throw StateError('offline');
    return envelope;
  }

  @override
  Future<PaymentOrderEnvelopeDto> createMemberOrder(CreateOrderRequestDto body) =>
      throw UnimplementedError();

  @override
  Future<PaymentOrderEnvelopeDto> createGameOrder(CreateOrderRequestDto body) =>
      throw UnimplementedError();

  @override
  Future<PaymentOrderEnvelopeDto> queryStatus(OrderStatusRequestDto body) =>
      throw UnimplementedError();

  @override
  Future<PaidListEnvelopeDto> fetchPaidList({
    int? page,
    String? keyword,
    String? orderType,
    String? userId,
    String? startDate,
    String? endDate,
  }) => throw UnimplementedError();
}

class _FakeGameRepository implements GameRepository {
  _FakeGameRepository({this.fail = false});

  final bool fail;
  int clearCalls = 0;

  @override
  Future<void> clearCache() async {
    clearCalls++;
    if (fail) throw StateError('disk busy');
  }

  @override
  Future<GameListResult> fetchGames(GameListQuery query) => throw UnimplementedError();

  @override
  Future<GameDetail> fetchGameDetail(String articleId) => throw UnimplementedError();

  @override
  Future<GameStats> fetchStats() => throw UnimplementedError();

  @override
  Future<List<GameNote>> fetchNotes({int page = 1, int pageSize = 20, int? type}) =>
      throw UnimplementedError();

  @override
  Future<int> fetchTodayCount() => throw UnimplementedError();

  @override
  Future<List<GameSummary>> fetchRecentlyCached({int limit = 10}) => throw UnimplementedError();
}

void main() {
  setUp(() => GetIt.I.reset());
  tearDown(() => GetIt.I.reset());

  test('fetchBoxDownloadLinks extracts and deduplicates links from the DTO', () async {
    final _FakePayApi api = _FakePayApi(
      envelope: const BoxDownloadLinksEnvelopeDto(
        code: 0,
        data: <String>[
          ' https://example.com/box-setup.exe ',
          'https://example.com/box-setup.exe',
          '',
          '   ',
          'https://mirror.example.com/box.zip',
        ],
      ),
    );
    final SystemRepositoryImpl repo = SystemRepositoryImpl(api);

    expect(await repo.fetchBoxDownloadLinks(), <String>[
      'https://example.com/box-setup.exe',
      'https://mirror.example.com/box.zip',
    ]);
    expect(api.calls, 1);
  });

  test('normalizeBoxDownloadLinks handles structured link objects', () {
    expect(
      normalizeBoxDownloadLinks(<Object?>[
        'https://a.example/1',
        <String, dynamic>{'url': 'https://b.example/2'},
        <String, dynamic>{'link': 'https://c.example/3'},
        <String, dynamic>{'name': 'no-url'},
        const <dynamic>['https://d.example/4'],
        null,
      ]),
      <String>[
        'https://a.example/1',
        'https://b.example/2',
        'https://c.example/3',
        'https://d.example/4',
      ],
    );
  });

  test('fetchBoxDownloadLinks degrades to empty on business error or transport failure', () async {
    final SystemRepositoryImpl business = SystemRepositoryImpl(
      _FakePayApi(envelope: const BoxDownloadLinksEnvelopeDto(code: 500, message: 'error')),
    );
    expect(await business.fetchBoxDownloadLinks(), isEmpty);

    final SystemRepositoryImpl offline = SystemRepositoryImpl(
      _FakePayApi(envelope: const BoxDownloadLinksEnvelopeDto(), fail: true),
    );
    expect(await offline.fetchBoxDownloadLinks(), isEmpty);
  });

  test('clearCache is a no-op without GameRepository and delegates when registered', () async {
    final SystemRepositoryImpl repo = SystemRepositoryImpl(
      _FakePayApi(envelope: const BoxDownloadLinksEnvelopeDto()),
    );
    await repo.clearCache();

    final _FakeGameRepository game = _FakeGameRepository();
    GetIt.I.registerSingleton<GameRepository>(game);
    await repo.clearCache();
    expect(game.clearCalls, 1);

    await GetIt.I.reset();
    GetIt.I.registerSingleton<GameRepository>(_FakeGameRepository(fail: true));
    await expectLater(repo.clearCache(), throwsA(isA<StateError>()));
  });
}
