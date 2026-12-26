import 'package:flutter/widgets.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// Labels for discovery-specific UI that extends the shared `gxk_l10n` catalog.
class DiscoveryLabels {
  const DiscoveryLabels._(this.isEnglish);

  static DiscoveryLabels of([BuildContext? context]) =>
      DiscoveryLabels._(LocaleSettings.currentLocale == AppLocale.en);

  final bool isEnglish;

  String get title => isEnglish ? 'Discover' : '发现';
  String get rank => isEnglish ? 'Ranks' : '排行榜';
  String get recommend => isEnglish ? 'Recommend' : '游戏推荐';
  String get topics => isEnglish ? 'Topics' : '游戏专题';
  String get music => isEnglish ? 'Music links' : '音乐导航';
  String get subtitle =>
      isEnglish ? 'Ranks · Recommendations · Topics · Music navigation' : '排行 · 推荐 · 专题 · 音乐导航';
  String get today => isEnglish ? 'Today' : '今日';
  String get yesterday => isEnglish ? 'Yesterday' : '昨日';
  String get thisMonth => isEnglish ? 'This month' : '本月';
  String get top15 => isEnglish ? 'Top 15' : 'Top 15';
  String get downloads => isEnglish ? 'downloads' : '次下载';
  String get noRanks => isEnglish ? 'No ranking data yet' : '暂无排行榜数据';

  String get pickTypes => isEnglish ? 'Pick genres (multi-select)' : '游戏类型（可多选）';
  String get mood => isEnglish ? 'Your mood (single choice)' : '此刻心情（单选）';
  String get noTypeSelected => isEnglish ? 'All genres' : '未选则全库随机';
  String get generate => isEnglish ? 'Generate picks' : '生成推荐';
  String get nextBatch => isEnglish ? 'Another batch' : '换一批';
  String get emptyRecommend =>
      isEnglish ? 'No picks yet — tap Generate picks' : '还没有推荐结果，点击「生成推荐」试试';
  String get recommendHint => isEnglish
      ? 'Select genres and a mood, then generate a fresh batch.'
      : '选择喜欢的类型与此刻心情，生成一批适合现在玩的游戏。';

  String get articles => isEnglish ? 'articles' : '篇游戏';
  String get emptyTopics => isEnglish ? 'No topics available' : '暂无专题';
  String get emptyArticles => isEnglish ? 'No articles in this topic' : '该专题暂无文章';
  String get loadMore => isEnglish ? 'Load more' : '加载更多';
  String get noMore => isEnglish ? 'No more articles' : '没有更多了';

  String get musicHint => isEnglish
      ? 'External music resources grouped into 9 categories; links open in your browser.'
      : '9 类音乐资源外链导航，点击卡片在新窗口打开对应站点。';
  String get openLink => isEnglish ? 'Open' : '打开站点';
  String get copyLink => isEnglish ? 'Copy URL' : '复制链接';
  String get linkCopied => isEnglish ? 'Link copied' : '链接已复制';
  String get linkUnavailable =>
      isEnglish ? 'Cannot open the browser; URL copied instead.' : '无法唤起浏览器，已复制链接';
  String get emptyMusic => isEnglish ? 'No music sites available' : '暂无音乐站点';
}
