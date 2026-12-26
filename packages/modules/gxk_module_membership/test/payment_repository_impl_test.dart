import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/payment_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakePayApi implements PayApi {
  _FakePayApi({this.order, this.status});

  final PaymentOrderEnvelopeDto? order;
  final PaymentOrderEnvelopeDto? status;
  CreateOrderRequestDto? lastCreate;
  OrderStatusRequestDto? lastStatus;
  int createCalls = 0;
  int statusCalls = 0;

  @override
  Future<PaymentOrderEnvelopeDto> createMemberOrder(CreateOrderRequestDto body) async {
    createCalls++;
    lastCreate = body;
    return order ?? const PaymentOrderEnvelopeDto();
  }

  @override
  Future<PaymentOrderEnvelopeDto> createGameOrder(CreateOrderRequestDto body) async {
    createCalls++;
    lastCreate = body;
    return order ?? const PaymentOrderEnvelopeDto();
  }

  @override
  Future<PaymentOrderEnvelopeDto> queryStatus(OrderStatusRequestDto body) async {
    statusCalls++;
    lastStatus = body;
    return status ?? const PaymentOrderEnvelopeDto();
  }

  @override
  Future<PaidListEnvelopeDto> fetchPaidList({
    int? page,
    String? keyword,
    String? orderType,
    String? userId,
    String? startDate,
    String? endDate,
  }) => throw UnimplementedError();

  @override
  Future<BoxDownloadLinksEnvelopeDto> fetchBoxDownloadLinks() => throw UnimplementedError();
}

class _FakeInteractionApi implements InteractionApi {
  _FakeInteractionApi({this.purchased = const GamePurchasedEnvelopeDto()});

  final GamePurchasedEnvelopeDto purchased;
  String? lastArticleId;

  @override
  Future<GamePurchasedEnvelopeDto> isGamePurchased({required String articleId}) async {
    lastArticleId = articleId;
    return purchased;
  }

  @override
  Future<ApiAckDto> saveNote(SaveNoteRequestDto body) => throw UnimplementedError();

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
  Future<UserInfoEnvelopeDto> fetchUserInfo(String id) => throw UnimplementedError();

  @override
  Future<ApiAckDto> saveUser(SaveUserRequestDto body) => throw UnimplementedError();
}

void main() {
  late GxkDatabase database;
  late _FakeInteractionApi interaction;

  setUp(() {
    database = GxkDatabase(NativeDatabase.memory());
    interaction = _FakeInteractionApi();
  });

  tearDown(() async {
    await database.close();
  });

  test('createMemberOrder maps 30/90/0 tiers to planId and fee', () async {
    final _FakePayApi api = _FakePayApi(
      order: const PaymentOrderEnvelopeDto(
        data: PaymentOrderDto(outTradeNo: 'M-1', status: 'PENDING', qrCode: 'weixin://qr/1'),
      ),
    );
    final PaymentRepositoryImpl paymentRepo = PaymentRepositoryImpl(
      api,
      interaction,
      database.ordersCacheDao,
    );

    final PaymentOrder monthly = await paymentRepo.createMemberOrder(30);
    expect(api.lastCreate?.memberPlanId, '30');
    expect(api.lastCreate?.totalFeeFen, 800);
    expect(monthly.orderId, 'M-1');
    expect(monthly.qrCode, 'weixin://qr/1');
    expect((await database.ordersCacheDao.find('M-1'))?.status, 'PENDING');

    await paymentRepo.createMemberOrder(90);
    expect(api.lastCreate?.memberPlanId, '90');
    expect(api.lastCreate?.totalFeeFen, 2000);

    await paymentRepo.createMemberOrder(0);
    expect(api.lastCreate?.memberPlanId, 'lifetime');
    expect(api.lastCreate?.totalFeeFen, 4900);
    expect(api.createCalls, 3);

    await expectLater(
      paymentRepo.createMemberOrder(7),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.kind, 'kind', FailureKind.business)),
    );
  });

  test('createGameOrder, queryStatus and isGamePurchased guard inputs and map failures', () async {
    final _FakePayApi api = _FakePayApi(
      order: const PaymentOrderEnvelopeDto(
        data: PaymentOrderDto(outTradeNo: 'G-1', articleId: 'a1'),
      ),
      status: const PaymentOrderEnvelopeDto(
        data: PaymentOrderDto(outTradeNo: 'G-1', status: 'SUCCESS'),
      ),
    );
    final PaymentRepositoryImpl paymentRepo = PaymentRepositoryImpl(
      api,
      interaction,
      database.ordersCacheDao,
    );

    final PaymentOrder created = await paymentRepo.createGameOrder(' a1 ');
    expect(created.orderId, 'G-1');
    expect(api.lastCreate?.articleId, 'a1');

    final PaymentOrder queried = await paymentRepo.queryStatus(' G-1 ');
    expect(queried.status, 'SUCCESS');
    expect(api.lastStatus?.outTradeNo, 'G-1');
    expect((await database.ordersCacheDao.find('G-1'))?.status, 'SUCCESS');

    await expectLater(paymentRepo.createGameOrder('  '), throwsA(isA<AppFailure>()));
    await expectLater(paymentRepo.queryStatus(''), throwsA(isA<AppFailure>()));

    final _FakePayApi failing = _FakePayApi(
      status: const PaymentOrderEnvelopeDto(code: 500, message: '订单不存在'),
    );
    await expectLater(
      PaymentRepositoryImpl(failing, interaction, database.ordersCacheDao).queryStatus('X'),
      throwsA(isA<AppFailure>().having((AppFailure e) => e.message, 'message', '订单不存在')),
    );

    interaction = _FakeInteractionApi(purchased: const GamePurchasedEnvelopeDto(data: true));
    expect(
      await PaymentRepositoryImpl(
        _FakePayApi(),
        interaction,
        database.ordersCacheDao,
      ).isGamePurchased(' a1 '),
      isTrue,
    );
    expect(interaction.lastArticleId, 'a1');
  });
}
