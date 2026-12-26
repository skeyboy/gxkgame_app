import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_database/gxk_database.dart';
import 'package:gxk_module_membership/src/data/membership_mapper.dart';
import 'package:gxk_network/gxk_network.dart';

void main() {
  test('mapPointsInfo resolves points, check-in and VIP expiry', () {
    final PointsInfo info = mapPointsInfo(
      const PointsInfoDto(
        points: '42',
        continuousDays: '5',
        isChecked: true,
        vipExpireDate: '12/24/2027 16:22:04',
        name: '站长',
        email: 'a@gxkgame.com',
      ),
      now: DateTime(2026, 12, 27),
    );
    expect(info.points, 42);
    expect(info.continuousDays, 5);
    expect(info.checkedInToday, isTrue);
    expect(info.isVip, isTrue);
    expect(info.isPermanentVip, isFalse);
    expect(info.vipExpireDate, DateTime(2027, 12, 24, 16, 22, 4));
    expect(info.userName, '站长');
    expect(info.email, 'a@gxkgame.com');

    final PointsInfo expired = mapPointsInfo(
      const PointsInfoDto(points: 1, vipExpireDate: '2020-01-01'),
      now: DateTime(2026, 12, 27),
    );
    expect(expired.isVip, isFalse);
    expect(mapPointsInfo(null), const PointsInfo());
    expect(mapPointsInfo(const PointsInfoDto(isPermanent: true)).isPermanentVip, isTrue);
  });

  test('activity result mappers pick data message before envelope fallback', () {
    final CheckinResult checkin = mapCheckinResult(
      const ActivityResultEnvelopeDto(
        message: 'envelope',
        data: ActivityResultDto(points: '10', continuousDays: '3', pointsAwarded: '2'),
      ),
    );
    expect(checkin.points, 10);
    expect(checkin.continuousDays, 3);
    expect(checkin.pointsAwarded, 2);
    expect(checkin.message, 'envelope');

    final LotteryResult lottery = mapLotteryResult(
      const ActivityResultEnvelopeDto(
        data: ActivityResultDto(prizeName: '会员时长', days: '7', points: '35'),
      ),
    );
    expect(lottery.prizeName, '会员时长');
    expect(lottery.days, 7);
    expect(lottery.points, 35);

    final RedeemResult redeem = mapRedeemResult(
      const ActivityResultEnvelopeDto(
        code: 0,
        message: '兑换成功',
        data: ActivityResultDto(days: '30'),
      ),
    );
    expect(redeem.days, 30);
    expect(redeem.message, '兑换成功');
  });

  test('mapPaymentOrder tolerates alternative DTO field names', () {
    final PaymentOrder order = mapPaymentOrder(
      const PaymentOrderDto(
        outTradeNo: 'OUT-1',
        orderType: 'MEMBER',
        totalFee: 800,
        codeUrl: 'weixin://qr/abc',
        paidAt: '12/27/2026 10:20:00',
      ),
    );
    expect(order.orderId, 'OUT-1');
    expect(order.type, 'MEMBER');
    expect(order.amount, 8.0);
    expect(order.qrCode, 'weixin://qr/abc');
    expect(order.createdAt, DateTime(2026, 12, 27, 10, 20));
  });

  test('favorite and cache mappers round-trip', () {
    final FavoriteItem item = mapFavoriteItem(
      const FavoriteItemDto(
        articleId: ' 93ouaatos4c0 ',
        title: ' 黑神话：悟空 ',
        categoryName: '动作游戏',
        addTime: '12/24/2026 20:25:26',
      ),
    );
    expect(item.articleId, '93ouaatos4c0');
    expect(item.title, '黑神话：悟空');
    expect(item.categoryName, '动作游戏');
    expect(item.addedAt, DateTime(2026, 12, 24, 20, 25, 26));

    final FavoriteCacheRecord cache = toFavoriteCache(item);
    expect(mapCachedFavorite(cache), item);

    final OrderCacheRecord orderCache = toOrderCache(
      const PaymentOrder(orderId: 'O-1', status: 'SUCCESS', amount: 8),
    );
    expect(mapOrderCache(orderCache).status, 'SUCCESS');
    expect(mapOrderCache(orderCache).amount, 8);
    expect(
      mapDownloadLog(
        DownloadLog(
          id: 1,
          articleId: 'a1',
          title: '游戏',
          action: 'download',
          createdAt: DateTime(2026, 12, 27),
        ),
      ).action,
      'download',
    );
  });

  test('plan tiers, activation code and payment status helpers', () {
    expect(memberPlanIdOf(30), '30');
    expect(memberPlanIdOf(90), '90');
    expect(memberPlanIdOf(0), 'lifetime');
    expect(memberPlanFeeFenOf(30), 800);
    expect(memberPlanFeeFenOf(90), 2000);
    expect(memberPlanFeeFenOf(0), 4900);
    expect(() => memberPlanIdOf(7), throwsA(isA<AppFailure>()));

    expect(normalizeActivationCode(' abcd efgh ijkl '), 'ABCD-EFGH-IJKL');
    expect(() => normalizeActivationCode('BAD-CODE'), throwsA(isA<AppFailure>()));

    expect(isPaymentSuccess('SUCCESS'), isTrue);
    expect(isPaymentSuccess('已支付'), isTrue);
    expect(isPaymentSuccess('1'), isTrue);
    expect(isPaymentSuccess('PENDING'), isFalse);
    expect(isPaymentClosed('CLOSED'), isTrue);
    expect(isPaymentClosed('支付失败'), isTrue);
    expect(isPaymentClosed('PENDING'), isFalse);

    const PaymentOrder pending = PaymentOrder(orderId: '1', status: 'PENDING');
    expect(
      shouldContinuePolling(
        order: pending,
        elapsed: const Duration(seconds: 10),
        timeout: const Duration(seconds: 90),
      ),
      isTrue,
    );
    expect(
      shouldContinuePolling(
        order: pending,
        elapsed: const Duration(seconds: 100),
        timeout: const Duration(seconds: 90),
      ),
      isFalse,
    );
    expect(
      shouldContinuePolling(
        order: PaymentOrder(orderId: '1', status: 'SUCCESS'),
        elapsed: Duration.zero,
        timeout: const Duration(seconds: 90),
      ),
      isFalse,
    );
    expect(mapApiFailure(401, '', '登录失效').isUnauthorized, isTrue);
    expect(mapApiFailure(500, '', '服务器错误').kind, FailureKind.business);
  });
}
