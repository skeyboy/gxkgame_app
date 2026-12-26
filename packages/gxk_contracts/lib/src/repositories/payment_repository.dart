import '../models/membership_models.dart';

/// WeChat Pay order creation and polling contract.
abstract interface class PaymentRepository {
  /// `POST /WechatPay/member/create` — [tier] maps to memberPlanId (30/90/lifetime).
  Future<PaymentOrder> createMemberOrder(int tier);

  /// `POST /WechatPay/game/create`.
  Future<PaymentOrder> createGameOrder(String articleId);

  /// `POST /WechatPay/status` — poll payment state by outTradeNo.
  Future<PaymentOrder> queryStatus(String orderId);

  /// `GET /Game/game-purchased`.
  Future<bool> isGamePurchased(String articleId);
}
