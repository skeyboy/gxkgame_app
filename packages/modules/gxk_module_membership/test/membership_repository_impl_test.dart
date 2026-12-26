import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeActivityApi implements ActivityApi {
  _FakeActivityApi({this.points = const PointsInfoEnvelopeDto(), this.activity});

  final PointsInfoEnvelopeDto points;
  final ActivityResultEnvelopeDto? activity;
  RedeemCodeRequestDto? lastRedeem;
  int calls = 0;

  @override
  Future<PointsInfoEnvelopeDto> fetchPointsInfo() async {
    calls++;
    return points;
  }

  @override
  Future<ActivityResultEnvelopeDto> checkin() async {
    calls++;
    return activity ?? const ActivityResultEnvelopeDto();
  }

  @override
  Future<ActivityResultEnvelopeDto> lottery() async {
    calls++;
    return activity ?? const ActivityResultEnvelopeDto();
  }

  @override
  Future<ActivityResultEnvelopeDto> limitedTimeLottery() async {
    calls++;
    return activity ?? const ActivityResultEnvelopeDto();
  }

  @override
  Future<ActivityResultEnvelopeDto> redeemCode(RedeemCodeRequestDto body) async {
    calls++;
    lastRedeem = body;
    return activity ?? const ActivityResultEnvelopeDto();
  }

  @override
  Future<ActivationCodeEnvelopeDto> fetchActivationCodes({
    String? keyword,
    int? page,
    int? pageSize,
  }) => throw UnimplementedError();

  @override
  Future<ActivationCodeEnvelopeDto> generateCodes(GenerateCodesRequestDto body) =>
      throw UnimplementedError();

  @override
  Future<ActivityUsersEnvelopeDto> fetchUsers({String? keyword, int? page, int? pageSize}) =>
      throw UnimplementedError();

  @override
  Future<ActivityStatisticsEnvelopeDto> fetchStatistics({int? days}) => throw UnimplementedError();
}

class _FakePayApi implements PayApi {
  _FakePayApi({this.paidList = const PaidListEnvelopeDto(), this.fail = false});

  final PaidListEnvelopeDto paidList;
  final bool fail;
  int calls = 0;

  @override
  Future<PaidListEnvelopeDto> fetchPaidList({
    int? page,
    String? keyword,
    String? orderType,
    String? userId,
    String? startDate,
    String? endDate,
  }) async {
    calls++;
    if (fail) throw const AppFailure.network('offline');
    return paidList;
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
  Future<BoxDownloadLinksEnvelopeDto> fetchBoxDownloadLinks() => throw UnimplementedError();
}

void main() {
  late GxkDatabase database;

  setUp(() {
    database = GxkDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('fetchPointsInfo maps DTO and maps API business failures', () async {
    final _FakeActivityApi api = _FakeActivityApi(
      points: const PointsInfoEnvelopeDto(
        data: PointsInfoDto(points: '20', continuousDays: '4', isChecked: true),
      ),
    );
    final MembershipRepositoryImpl repo = MembershipRepositoryImpl(
      api,
      _FakePayApi(),
      database.ordersCacheDao,
    );

    final PointsInfo info = await repo.fetchPointsInfo();
    expect(info.points, 20);
    expect(info.continuousDays, 4);
    expect(info.checkedInToday, isTrue);

    final MembershipRepositoryImpl failing = MembershipRepositoryImpl(
      _FakeActivityApi(points: const PointsInfoEnvelopeDto(code: 401, message: '未登录')),
      _FakePayApi(),
      database.ordersCacheDao,
    );
    await expectLater(
      failing.fetchPointsInfo(),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.isUnauthorized, 'unauthorized', isTrue)),
    );
  });

  test('checkin / lottery / limitedLottery / redeemCode map results and normalize codes', () async {
    final _FakeActivityApi checkinApi = _FakeActivityApi(
      activity: const ActivityResultEnvelopeDto(
        data: ActivityResultDto(points: '12', continuousDays: '3', pointsAwarded: '2'),
      ),
    );
    final MembershipRepositoryImpl repo = MembershipRepositoryImpl(
      checkinApi,
      _FakePayApi(),
      database.ordersCacheDao,
    );

    final CheckinResult checkin = await repo.checkin();
    expect(checkin.pointsAwarded, 2);
    expect(checkin.continuousDays, 3);

    final LotteryResult lottery = await repo.lottery();
    expect(lottery.points, 12);

    final _FakeActivityApi limitedApi = _FakeActivityApi(
      activity: const ActivityResultEnvelopeDto(
        data: ActivityResultDto(prizeName: '限时礼包', days: '2'),
      ),
    );
    final LotteryResult limited = await MembershipRepositoryImpl(
      limitedApi,
      _FakePayApi(),
      database.ordersCacheDao,
    ).limitedLottery();
    expect(limited.prizeName, '限时礼包');
    expect(limited.days, 2);

    final _FakeActivityApi redeemApi = _FakeActivityApi(
      activity: const ActivityResultEnvelopeDto(data: ActivityResultDto(days: '30')),
    );
    final RedeemResult redeem = await MembershipRepositoryImpl(
      redeemApi,
      _FakePayApi(),
      database.ordersCacheDao,
    ).redeemCode('abcd-efgh-ijkl');
    expect(redeem.days, 30);
    expect(redeemApi.lastRedeem?.code, 'ABCD-EFGH-IJKL');

    await expectLater(
      repo.redeemCode('invalid'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.business)),
    );
  });

  test('fetchPaidList caches remote orders and falls back to offline snapshot', () async {
    final _FakePayApi payApi = _FakePayApi(
      paidList: const PaidListEnvelopeDto(
        data: <PaymentOrderDto>[PaymentOrderDto(orderId: 'ORD-1', status: 'SUCCESS', amount: 8)],
      ),
    );
    final MembershipRepositoryImpl repo = MembershipRepositoryImpl(
      _FakeActivityApi(),
      payApi,
      database.ordersCacheDao,
    );

    final List<PaymentOrder> online = await repo.fetchPaidList();
    expect(online.single.orderId, 'ORD-1');
    expect(online.single.amount, 8);
    expect((await database.ordersCacheDao.find('ORD-1'))?.status, 'SUCCESS');

    final MembershipRepositoryImpl offline = MembershipRepositoryImpl(
      _FakeActivityApi(),
      _FakePayApi(fail: true),
      database.ordersCacheDao,
    );
    final List<PaymentOrder> cached = await offline.fetchPaidList();
    expect(cached.single.orderId, 'ORD-1');
    expect(cached.single.status, 'SUCCESS');
  });
}
