import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [PaymentRepository] backed by `PayApi` and `InteractionApi`.
///
/// Created / queried orders are mirrored into `OrdersCacheDao` as offline
/// snapshots; cache failures never break the payment flow.
@Singleton(as: PaymentRepository)
class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._payApi, this._interactionApi, this._ordersCacheDao);

  final PayApi _payApi;
  final InteractionApi _interactionApi;
  final OrdersCacheDao _ordersCacheDao;

  @override
  Future<PaymentOrder> createMemberOrder(int tier) async {
    final String planId = memberPlanIdOf(tier);
    final int feeFen = memberPlanFeeFenOf(tier);
    final String description = memberPlanDescriptionOf(tier);
    final PaymentOrderEnvelopeDto dto = await guardGxkApi(
      () => _payApi.createMemberOrder(
        CreateOrderRequestDto(memberPlanId: planId, description: description, totalFeeFen: feeFen),
      ),
    );
    if (dto.code != 0 || dto.data == null) {
      throw mapApiFailure(dto.code, dto.message, '创建会员订单失败');
    }
    final PaymentOrder order = mapPaymentOrder(dto.data!);
    await _cacheOrder(order);
    return order;
  }

  @override
  Future<PaymentOrder> createGameOrder(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) {
      throw const AppFailure.business(-1, '缺少游戏文章 ID');
    }
    final PaymentOrderEnvelopeDto dto = await guardGxkApi(
      () => _payApi.createGameOrder(CreateOrderRequestDto(articleId: id, description: '单游戏解锁')),
    );
    if (dto.code != 0 || dto.data == null) {
      throw mapApiFailure(dto.code, dto.message, '创建游戏订单失败');
    }
    final PaymentOrder order = mapPaymentOrder(dto.data!);
    await _cacheOrder(order);
    return order;
  }

  @override
  Future<PaymentOrder> queryStatus(String orderId) async {
    final String id = orderId.trim();
    if (id.isEmpty) {
      throw const AppFailure.business(-1, '缺少订单号');
    }
    final PaymentOrderEnvelopeDto dto = await guardGxkApi(
      () => _payApi.queryStatus(OrderStatusRequestDto(outTradeNo: id)),
    );
    if (dto.code != 0 || dto.data == null) {
      throw mapApiFailure(dto.code, dto.message, '查询支付状态失败');
    }
    final PaymentOrder order = mapPaymentOrder(dto.data!);
    await _cacheOrder(order);
    return order;
  }

  @override
  Future<bool> isGamePurchased(String articleId) async {
    final String id = articleId.trim();
    if (id.isEmpty) return false;
    final GamePurchasedEnvelopeDto dto = await guardGxkApi(
      () => _interactionApi.isGamePurchased(articleId: id),
    );
    if (dto.code != 0) {
      throw mapApiFailure(dto.code, dto.message, '查询游戏购买状态失败');
    }
    return dto.purchased;
  }

  Future<void> _cacheOrder(PaymentOrder order) async {
    if (order.orderId.isEmpty) return;
    try {
      await _ordersCacheDao.upsert(toOrderCache(order));
    } catch (_) {
      // Cache writes are best-effort.
    }
  }
}
