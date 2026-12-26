import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_network/gxk_network.dart';

/// Canonical member plan tiers and activity constants.
abstract final class MembershipPlans {
  static const int monthlyTier = 30;
  static const int quarterlyTier = 90;
  static const int lifetimeTier = 0;

  /// Points consumed by a normal lottery draw after the free first draw.
  static const int lotteryCost = 15;

  /// Upper bound for a single paid-list / favorites / download-log request.
  static const int maxPageSize = 20;
}

/// Converts a non-zero API `code` into [AppFailure]; 401 is treated as
/// unauthorized so the UI can guide the user back to `/login`.
AppFailure mapApiFailure(int code, String message, String fallback) {
  final String trimmed = message.trim();
  if (code == 401) {
    return AppFailure.unauthorized(trimmed.isEmpty ? '登录已过期，请重新登录' : trimmed);
  }
  return AppFailure.business(code == 0 ? -1 : code, trimmed.isEmpty ? fallback : trimmed);
}

/// Maps `PointsInfoDto` to the contract model, deriving VIP status from either
/// the explicit flag, the permanent flag or a future expiry date.
PointsInfo mapPointsInfo(PointsInfoDto? dto, {DateTime? now}) {
  if (dto == null) return const PointsInfo();
  final DateTime? expireDate = parseGxkDate(dto.vipExpireDate);
  final bool permanent = dto.resolvedIsPermanentVip;
  final bool activeExpiry = expireDate != null && expireDate.isAfter(now ?? DateTime.now());
  final bool isVip = permanent || activeExpiry || (dto.isVip ?? false);
  return PointsInfo(
    points: dto.resolvedPoints,
    continuousDays: dto.resolvedContinuousDays,
    checkedInToday: dto.resolvedCheckedInToday,
    isVip: isVip,
    isPermanentVip: permanent,
    vipExpireDate: expireDate,
    userName: dto.resolvedUserName,
    email: dto.email ?? '',
  );
}

CheckinResult mapCheckinResult(ActivityResultEnvelopeDto envelope) {
  final ActivityResultDto? data = envelope.data;
  final String message = _pickMessage(data?.message, envelope.message, '打卡成功');
  return CheckinResult(
    points: data?.resolvedPoints ?? 0,
    continuousDays: data?.resolvedContinuousDays ?? 0,
    pointsAwarded: data?.resolvedPointsAwarded ?? 0,
    message: message,
  );
}

LotteryResult mapLotteryResult(ActivityResultEnvelopeDto envelope, {String fallback = '抽奖完成'}) {
  final ActivityResultDto? data = envelope.data;
  return LotteryResult(
    prizeName: data?.prizeName?.trim() ?? '',
    days: data?.resolvedDays ?? 0,
    points: data?.resolvedPoints ?? 0,
    message: _pickMessage(data?.message, envelope.message, fallback),
  );
}

RedeemResult mapRedeemResult(ActivityResultEnvelopeDto envelope) {
  final ActivityResultDto? data = envelope.data;
  return RedeemResult(
    days: data?.resolvedDays ?? 0,
    message: _pickMessage(data?.message, envelope.message, '兑换成功'),
  );
}

PaymentOrder mapPaymentOrder(PaymentOrderDto dto) => PaymentOrder(
  orderId: dto.resolvedOrderId,
  type: (dto.type ?? dto.orderType ?? '').trim(),
  amount: dto.resolvedAmount,
  status: (dto.status ?? '').trim(),
  payUrl: (dto.payUrl ?? '').trim(),
  qrCode: dto.resolvedQrCode.trim(),
  articleId: dto.articleId,
  createdAt: parseGxkDate(dto.createdAt ?? dto.paidAt),
);

FavoriteItem mapFavoriteItem(FavoriteItemDto dto) => FavoriteItem(
  articleId: dto.articleId.trim(),
  title: dto.title.trim(),
  categoryName: (dto.categoryName ?? '').trim(),
  addedAt: parseGxkDate(dto.addTime ?? dto.createdAt),
);

FavoriteItem mapCachedFavorite(FavoriteCacheRecord record) => FavoriteItem(
  articleId: record.articleId,
  title: record.title,
  categoryName: (record.categoryName ?? '').trim(),
  addedAt: record.addedAt,
);

FavoriteCacheRecord toFavoriteCache(FavoriteItem item) => FavoriteCacheRecord(
  articleId: item.articleId,
  title: item.title,
  categoryName: item.categoryName.isEmpty ? null : item.categoryName,
  addedAt: item.addedAt ?? DateTime.now(),
);

DownloadRecord mapDownloadLog(DownloadLog row) => DownloadRecord(
  articleId: row.articleId,
  title: row.title,
  action: row.action,
  downloadType: '',
  createdAt: row.createdAt,
);

PaymentOrder mapOrderCache(OrderCacheRecord record) => PaymentOrder(
  orderId: record.orderId,
  type: record.type,
  status: record.status,
  amount: record.amount,
  createdAt: record.createdAt,
);

OrderCacheRecord toOrderCache(PaymentOrder order) => OrderCacheRecord(
  orderId: order.orderId,
  type: order.type,
  status: order.status,
  amount: order.amount,
  createdAt: order.createdAt ?? DateTime.now(),
);

/// Maps a plan tier (30 / 90 / 0) to the `memberPlanId` sent to
/// `POST /WechatPay/member/create`.
String memberPlanIdOf(int tier) => switch (tier) {
  MembershipPlans.monthlyTier => '30',
  MembershipPlans.quarterlyTier => '90',
  MembershipPlans.lifetimeTier || 365 || -1 => 'lifetime',
  _ => throw AppFailure.business(-1, '不支持的会员档位: $tier'),
};

/// Amount in fen for each sponsorship tier (8 / 20 / 49 赞助币).
int memberPlanFeeFenOf(int tier) => switch (tier) {
  MembershipPlans.monthlyTier => 800,
  MembershipPlans.quarterlyTier => 2000,
  MembershipPlans.lifetimeTier || 365 || -1 => 4900,
  _ => throw AppFailure.business(-1, '不支持的会员档位: $tier'),
};

String memberPlanDescriptionOf(int tier) => switch (tier) {
  MembershipPlans.monthlyTier => '包月会员（30 天）',
  MembershipPlans.quarterlyTier => '季度会员（90 天）',
  _ => '永久会员',
};

/// Normalises and validates an activation code in `XXXX-XXXX-XXXX` form.
String normalizeActivationCode(String raw) {
  final String cleaned = raw
      .trim()
      .toUpperCase()
      .replaceAll(RegExp(r'[\s_]+'), '-')
      .replaceAll(RegExp(r'-{2,}'), '-');
  if (!RegExp(r'^[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$').hasMatch(cleaned)) {
    throw const AppFailure.business(-1, '激活码格式应为 XXXX-XXXX-XXXX');
  }
  return cleaned;
}

/// Tolerant success check for `PaymentOrder.status`.
bool isPaymentSuccess(String status) {
  final String value = status.trim().toUpperCase();
  return const <String>{
    'SUCCESS',
    'PAID',
    'PAY_SUCCESS',
    'TRADE_SUCCESS',
    'FINISHED',
    '已支付',
    '支付成功',
    '1',
  }.contains(value);
}

/// Terminal failure states that should stop payment polling immediately.
bool isPaymentClosed(String status) {
  final String value = status.trim().toUpperCase();
  return const <String>{
    'CLOSED',
    'FAIL',
    'FAILED',
    'PAY_FAILED',
    'CANCELLED',
    'CANCELED',
    'EXPIRED',
    'REFUNDED',
    '已关闭',
    '支付失败',
    '-1',
    '3',
    '4',
  }.contains(value);
}

/// Pure termination predicate for the bounded payment status poller.
bool shouldContinuePolling({
  required PaymentOrder order,
  required Duration elapsed,
  required Duration timeout,
}) => !isPaymentSuccess(order.status) && !isPaymentClosed(order.status) && elapsed < timeout;

String _pickMessage(String? dataMessage, String? envelopeMessage, String fallback) {
  final String a = (dataMessage ?? '').trim();
  if (a.isNotEmpty) return a;
  final String b = (envelopeMessage ?? '').trim();
  return b.isEmpty ? fallback : b;
}
