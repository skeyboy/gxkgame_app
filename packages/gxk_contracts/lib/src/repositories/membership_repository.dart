import '../models/membership_models.dart';

/// Points, check-in, lottery and activation-code contract.
abstract interface class MembershipRepository {
  /// `GET /UserActivity/points-info`.
  Future<PointsInfo> fetchPointsInfo();

  /// `POST /UserActivity/checkin`.
  Future<CheckinResult> checkin();

  /// `POST /UserActivity/lottery`.
  Future<LotteryResult> lottery();

  /// `POST /UserActivity/limited-time-lottery`.
  Future<LotteryResult> limitedLottery();

  /// `POST /UserActivity/redeem-code`.
  Future<RedeemResult> redeemCode(String code);

  /// `GET /WechatPay/paidList`.
  Future<List<PaymentOrder>> fetchPaidList();
}
