import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [MembershipRepository] backed by `ActivityApi` and `PayApi`.
///
/// Every call goes through [guardGxkApi] and maps non-zero response codes to
/// [AppFailure]. Paid orders are mirrored into `OrdersCacheDao` so `/me/orders`
/// can still render an offline snapshot when the network is unavailable.
@Singleton(as: MembershipRepository)
class MembershipRepositoryImpl implements MembershipRepository {
  MembershipRepositoryImpl(this._activityApi, this._payApi, this._ordersCacheDao);

  final ActivityApi _activityApi;
  final PayApi _payApi;
  final OrdersCacheDao _ordersCacheDao;

  @override
  Future<PointsInfo> fetchPointsInfo() async {
    final PointsInfoEnvelopeDto dto = await guardGxkApi(_activityApi.fetchPointsInfo);
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '获取积分信息失败');
    }
    return mapPointsInfo(dto.data);
  }

  @override
  Future<CheckinResult> checkin() async {
    final ActivityResultEnvelopeDto dto = await guardGxkApi(_activityApi.checkin);
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '打卡失败');
    }
    return mapCheckinResult(dto);
  }

  @override
  Future<LotteryResult> lottery() async {
    final ActivityResultEnvelopeDto dto = await guardGxkApi(_activityApi.lottery);
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '抽奖失败');
    }
    return mapLotteryResult(dto, fallback: '抽奖完成');
  }

  @override
  Future<LotteryResult> limitedLottery() async {
    final ActivityResultEnvelopeDto dto = await guardGxkApi(_activityApi.limitedTimeLottery);
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '限时抽奖失败');
    }
    return mapLotteryResult(dto, fallback: '限时抽奖完成');
  }

  @override
  Future<RedeemResult> redeemCode(String code) async {
    final String normalized = normalizeActivationCode(code);
    final ActivityResultEnvelopeDto dto = await guardGxkApi(
      () => _activityApi.redeemCode(RedeemCodeRequestDto(code: normalized)),
    );
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '激活码兑换失败');
    }
    return mapRedeemResult(dto);
  }

  @override
  Future<List<PaymentOrder>> fetchPaidList() async {
    try {
      final PaidListEnvelopeDto dto = await guardGxkApi(() => _payApi.fetchPaidList());
      if (dto.code != 0) {
        throw mapApiFailure(dto.code, dto.message, '获取订单记录失败');
      }
      final List<PaymentOrder> orders = dto.data.map(mapPaymentOrder).toList(growable: false);
      await _cacheOrders(orders);
      return orders;
    } on AppFailure {
      final List<OrderCacheRecord> cached = await _ordersCacheDao.fetchAll();
      if (cached.isEmpty) rethrow;
      return cached.map(mapOrderCache).toList(growable: false);
    }
  }

  Future<void> _cacheOrders(List<PaymentOrder> orders) async {
    if (orders.isEmpty) return;
    try {
      await _ordersCacheDao.upsertAll(orders.map(toOrderCache).toList(growable: false));
    } catch (_) {
      // Cache writes are best-effort and never fail the remote call.
    }
  }
}
