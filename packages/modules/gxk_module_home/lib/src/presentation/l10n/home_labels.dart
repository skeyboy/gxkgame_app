import 'package:flutter/widgets.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// Labels for the home-specific UI that extends the shared `gxk_l10n` catalog.
///
/// The shared catalog is not modified by this module; new copy is selected by
/// the active locale so both zh-CN and en stay supported.
class HomeLabels {
  const HomeLabels._(this.isEnglish);

  static HomeLabels of([BuildContext? context]) =>
      HomeLabels._(LocaleSettings.currentLocale == AppLocale.en);

  final bool isEnglish;

  String get todayUpdates => isEnglish ? 'Today\'s updates' : '今日更新';
  String get mobileGames => isEnglish ? 'Mobile games' : '手游更新库';
  String get softwareGames => isEnglish ? 'Software' : '软件资源更新库';
  String get topics => isEnglish ? 'Topics' : '游戏专题';
  String get faq => isEnglish ? 'FAQ' : '常见问题';
  String get gameBox => isEnglish ? 'Game Box' : '游戏盒子';
  String get support => isEnglish ? 'Support' : '去赞赏';
  String get quickEntries => isEnglish ? 'Quick entries' : '快捷入口';
  String get latestUpdates => isEnglish ? 'Latest updates' : '最新更新';
  String get searchHint => isEnglish ? 'Search games / keywords' : '搜索游戏名 / 关键词';
  String get feedbackTitle => isEnglish ? 'Suggestions' : '意见弹幕';
  String get feedbackHint => isEnglish ? 'Have a suggestion? Leave a message' : '有建议或想找的游戏？发条弹幕吧';
  String get feedbackSubmit => isEnglish ? 'Send' : '发送';
  String get feedbackStatic => isEnglish ? 'Suggestions are always welcome' : '欢迎提出宝贵意见与资源需求';
  String get todayUpdateCount => isEnglish ? 'updates today' : '今日全站更新';
  String get bannerPlaceholder => isEnglish ? 'GXK Game Library' : '游戏更新库';

  String defaultBannerTitle(int index) => switch (index) {
    0 => isEnglish ? 'Today\'s updates · new & trending' : '今日全站更新 · 热门新游速览',
    1 => isEnglish ? 'Game library · categories & ranks' : '单机游戏更新库 · 分类与榜单',
    _ => isEnglish ? 'Game Box · auto-update your library' : '游戏盒子客户端 · 本地库自动更新',
  };
}
