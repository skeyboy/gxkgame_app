import 'package:flutter/widgets.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// Labels for system-specific UI that extends the shared `gxk_l10n` catalog.
class SystemLabels {
  const SystemLabels._(this.isEnglish);

  static SystemLabels of([BuildContext? context]) =>
      SystemLabels._(LocaleSettings.currentLocale == AppLocale.en);

  final bool isEnglish;

  String get gameBox => isEnglish ? 'Game box' : '游戏盒子';
  String get about => isEnglish ? 'About' : '关于我们';
  String get support => isEnglish ? 'Support' : '去赞赏';
  String get settings => isEnglish ? 'Settings' : '设置';
  String get pcOnly => isEnglish ? 'Available on PC only' : '请在 PC 端体验';
  String get pcOnlyHint => isEnglish
      ? 'The update library box is a Windows desktop client. Download it on a PC.'
      : '「更新库盒子」为 Windows 桌面客户端，请在 PC 端下载与安装。';

  String get features => isEnglish ? 'Features' : '核心特性';
  String get platform => isEnglish ? 'Platform' : '支持平台';
  String get downloads => isEnglish ? 'Download links' : '下载地址';
  String get version => isEnglish ? 'Version' : '版本信息';
  String get noLinks => isEnglish ? 'No download links available yet.' : '暂无可用下载链接';
  String get linksHint => isEnglish
      ? 'Links come from the server. Pick the mirror that works best for you.'
      : '以下链接由服务器实时返回，请选择适合的线路下载。';
  String get openLink => isEnglish ? 'Open' : '打开链接';
  String get copyLink => isEnglish ? 'Copy' : '复制链接';
  String get linkCopied => isEnglish ? 'Link copied' : '链接已复制';
  String get linkOpenFailed => isEnglish ? 'Cannot open link; copy it instead.' : '无法打开链接，请手动复制';

  String get aboutDonate => isEnglish ? 'Donation QR' : '赞赏码';
  String get aboutAccount => isEnglish ? 'Official account' : '微信公众号';
  String get aboutMiniProgram => isEnglish ? 'Mini program' : '小程序';
  String get aboutDisclaimer => isEnglish ? 'Disclaimer' : '免责声明';
  String get qrPlaceholder => isEnglish ? 'QR image pending' : '二维码图片待接入';

  String get supportHint => isEnglish
      ? 'Support the site and unlock VIP benefits: full-site direct links and priority help.'
      : '赞赏支持站点，解锁全站直链与优先解答等会员权益。';
  String get supportOpening => isEnglish ? 'Opening the sponsorship page…' : '正在前往赞赏会员页…';
  String get openSupport => isEnglish ? 'Go to sponsorship' : '前往赞赏会员';
  String get supportUnavailable => isEnglish
      ? 'Sponsorship service is unavailable right now. See the tiers below.'
      : '赞赏服务暂不可用，请先查看下方档位说明。';
  String coins(int count) => isEnglish ? '$count sponsor coins' : '$count 赞助币';
  String get freeViaMiniProgram => isEnglish
      ? 'Regular users can still watch ads in the mini program for free access.'
      : '普通用户仍可通过小程序看广告免费获取资源。';

  String get theme => isEnglish ? 'Theme' : '主题';
  String get themeSystem => isEnglish ? 'System' : '跟随系统';
  String get themeLight => isEnglish ? 'Light' : '浅色';
  String get themeDark => isEnglish ? 'Dark' : '深色';
  String get language => isEnglish ? 'Language' : '语言';
  String get languageHint =>
      isEnglish ? 'zh-CN / en — follows the app locale setting.' : 'zh-CN / en（界面语言随应用设置切换）';
  String get clearCache => isEnglish ? 'Clear cache' : '清除缓存';
  String get clearCacheHint => isEnglish
      ? 'Removes locally cached game data; server data is unaffected.'
      : '清除本机游戏缓存数据，不影响服务器资源。';
  String get clearing => isEnglish ? 'Clearing…' : '清除中…';
  String get cacheCleared => isEnglish ? 'Cache cleared' : '缓存已清除';
  String get cacheServiceUnavailable => isEnglish ? 'Cache service is not available' : '缓存服务暂不可用';
  String get cacheClearFailed => isEnglish ? 'Failed to clear cache' : '清除缓存失败';
  String get aboutEntry => isEnglish ? 'About & disclaimer' : '关于我们与免责声明';
}
