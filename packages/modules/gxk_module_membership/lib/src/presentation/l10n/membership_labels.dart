import 'package:flutter/widgets.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// Labels for membership-specific UI that extends the shared `gxk_l10n` catalog.
class MembershipLabels {
  const MembershipLabels._(this.isEnglish);

  static MembershipLabels of([BuildContext? context]) =>
      MembershipLabels._(LocaleSettings.currentLocale == AppLocale.en);

  final bool isEnglish;

  String get me => isEnglish ? 'Me' : '我的';
  String get profile => isEnglish ? 'Profile' : '个人资料';
  String get guest => isEnglish ? 'Guest' : '未登录';
  String get regularMember => isEnglish ? 'Regular user' : '普通用户';
  String get vip => isEnglish ? 'VIP' : '赞赏会员';
  String get permanentVip => isEnglish ? 'Lifetime VIP' : '永久会员';
  String get expireAt => isEnglish ? 'Expires' : '到期时间';
  String get points => isEnglish ? 'Points' : '积分';
  String get continuousDays => isEnglish ? 'Streak' : '连续打卡';
  String get favorites => isEnglish ? 'Favorites' : '我的收藏';
  String get downloads => isEnglish ? 'Download logs' : '下载记录';
  String get checkin => isEnglish ? 'Daily check-in' : '每日打卡';
  String get lottery => isEnglish ? 'Points lottery' : '积分抽奖';
  String get limitedLottery => isEnglish ? 'Limited lottery' : '限时抽奖';
  String get activate => isEnglish ? 'Activate code' : '激活码兑换';
  String get support => isEnglish ? 'Support & VIP' : '赞赏会员';
  String get orders => isEnglish ? 'Orders' : '我的订单';
  String get settings => isEnglish ? 'Settings' : '设置';
  String get editProfile => isEnglish ? 'Edit profile' : '编辑资料';
  String get loginRequired => isEnglish ? 'Please sign in to continue.' : '请先登录后再使用会员功能';
  String get loginNow => isEnglish ? 'Sign in' : '前往登录';
  String get restoring => isEnglish ? 'Restoring session…' : '正在恢复登录状态…';

  String get checkinHint =>
      isEnglish ? 'Check in daily for +1 point, with streak bonuses.' : '每日打卡 +1 积分，连续打卡还有额外奖励。';
  String get checkedInToday => isEnglish ? 'Checked in today' : '今日已打卡';
  String get notCheckedInToday => isEnglish ? 'Not checked in yet' : '今日未打卡';
  String get checkinNow => isEnglish ? 'Check in now' : '立即打卡';
  String get checkinSuccess => isEnglish ? 'Check-in succeeded' : '打卡成功';
  String get localCheckinHint =>
      isEnglish ? 'Checked in offline today (synced locally).' : '已记录本地打卡，联网后将同步。';

  String get lotteryHint =>
      isEnglish ? 'First draw is free, then 15 points per draw.' : '首次免费，之后 15 积分一次。';
  String get lotteryPool =>
      isEnglish ? 'Prize pool: 3 / 7 / 15 / 30 days of VIP' : '奖池：3 / 7 / 15 / 30 天会员时长';
  String get drawNow => isEnglish ? 'Draw now' : '开始抽奖';
  String get drawing => isEnglish ? 'Drawing…' : '抽奖中…';
  String get notEnoughPoints => isEnglish ? 'Need 15 points for the next draw.' : '积分不足 15，无法继续抽奖';
  String get lastPrize => isEnglish ? 'Last prize' : '本次抽中';
  String prizeDays(int days) => isEnglish ? '$days days VIP' : '$days 天会员';
  String prizePoints(int points) => isEnglish ? '$points points' : '$points 积分';

  String get limitedHint => isEnglish
      ? 'One free draw per day during the limited event.'
      : '限时活动每日一次，奖品为 1–5 天会员或 1–5 积分。';
  String get limitedOnce => isEnglish ? 'Already drawn today' : '今日已参与限时抽奖';

  String get activateHint =>
      isEnglish ? 'Enter your one-time code (XXXX-XXXX-XXXX).' : '输入一次性激活码（XXXX-XXXX-XXXX）兑换会员时长。';
  String get activateCode => isEnglish ? 'Activation code' : '激活码';
  String get redeem => isEnglish ? 'Redeem' : '立即兑换';
  String get redeeming => isEnglish ? 'Redeeming…' : '兑换中…';
  String get redeemSuccess => isEnglish ? 'Redeemed successfully' : '兑换成功，会员权益已生效';

  String get supportHint =>
      isEnglish ? 'Support the site and unlock VIP benefits.' : '赞赏支持站点，解锁全站直链与优先解答等会员权益。';
  String get monthlyPlan => isEnglish ? 'Monthly (30 days)' : '包月会员';
  String get quarterlyPlan => isEnglish ? 'Quarterly (90 days)' : '季度会员';
  String get lifetimePlan => isEnglish ? 'Lifetime' : '永久会员';
  String coins(int count) => isEnglish ? '$count sponsor coins' : '$count 赞助币';
  String get selectPlan => isEnglish ? 'Choose plan' : '选择档位';
  String get scanQr => isEnglish ? 'Scan with WeChat to pay' : '请使用微信扫码支付';
  String get qrCodeLabel => isEnglish ? 'Payment code / QR' : '支付二维码 / 链接';
  String get waitingPayment => isEnglish ? 'Waiting for payment…' : '等待支付结果…';
  String get paymentSucceeded => isEnglish ? 'Payment succeeded' : '支付成功，会员权益已更新';
  String get paymentTimeout =>
      isEnglish ? 'Payment check timed out. You can retry below.' : '支付状态查询已超时，请稍后重试';
  String get cancelPolling => isEnglish ? 'Stop checking' : '停止轮询';
  String get checkAgain => isEnglish ? 'Check status' : '查询支付状态';
  String get miniProgramFree => isEnglish
      ? 'Free access: regular users can still watch ads in the mini program.'
      : '普通用户仍可通过小程序看广告免费获取资源。';

  String get noFavorites => isEnglish ? 'No favorites yet' : '暂无收藏';
  String get noDownloads => isEnglish ? 'No download logs yet' : '暂无下载记录';
  String get noOrders => isEnglish ? 'No orders yet' : '暂无订单记录';
  String get offlineSnapshot => isEnglish ? 'Offline snapshot' : '离线快照';
  String get remove => isEnglish ? 'Remove' : '取消收藏';
  String get orderId => isEnglish ? 'Order' : '订单号';
  String get amount => isEnglish ? 'Amount' : '金额';
  String get status => isEnglish ? 'Status' : '状态';
  String get actionView => isEnglish ? 'Viewed' : '浏览';
  String get actionDownload => isEnglish ? 'Downloaded' : '下载';
  String get actionCopy => isEnglish ? 'Copied' : '复制';
  String actionLabel(String action) => switch (action) {
    'download' => actionDownload,
    'copy_code' || 'copy_link' => actionCopy,
    _ => actionView,
  };
  String get unknown => isEnglish ? 'Unknown' : '未知';
  String get submit => isEnglish ? 'Submit' : '提交';
  String get retry => isEnglish ? 'Retry' : '重试';
  String get loading => isEnglish ? 'Loading…' : '加载中…';
  String get error => isEnglish ? 'Something went wrong' : '出错了';
}
