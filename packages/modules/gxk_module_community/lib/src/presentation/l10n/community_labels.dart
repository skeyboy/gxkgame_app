import 'package:flutter/widgets.dart';
import 'package:gxk_l10n/gxk_l10n.dart';

/// Labels for community-specific UI that extends the shared `gxk_l10n` catalog.
class CommunityLabels {
  const CommunityLabels._(this.isEnglish);

  static CommunityLabels of([BuildContext? context]) =>
      CommunityLabels._(LocaleSettings.currentLocale == AppLocale.en);

  final bool isEnglish;

  String get title => isEnglish ? 'Community' : '社区';
  String get subtitle => isEnglish ? 'Resource requests · FAQ · About' : '求资源留言 · 常见问题 · 关于我们';
  String get notes => isEnglish ? 'Resource requests' : '求资源留言';
  String get faq => isEnglish ? 'FAQ' : '常见问题';
  String get about => isEnglish ? 'About' : '关于我们';

  String get notesHint => isEnglish
      ? 'Guests can read all messages. Publishing requires login and passes moderation before display.'
      : '游客可读；发表留言需登录，内容经站长审核后展示。';
  String get writePlaceholder =>
      isEnglish ? 'Which game or resource are you looking for?' : '想找哪款游戏或资源？写下留言吧…';
  String get publish => isEnglish ? 'Post note' : '发表留言';
  String get loginToPost => isEnglish ? 'Sign in to post' : '登录后发表';
  String get loginRequired => isEnglish ? 'Please sign in first to post a note.' : '请先登录后再发表留言。';
  String get auditHint => isEnglish ? 'Pending moderation — visible once approved.' : '留言需审核通过后展示';
  String get pinned => isEnglish ? 'Pinned' : '置顶';
  String get webmasterReply => isEnglish ? 'Webmaster reply' : '站长回复';
  String get member => isEnglish ? 'Member' : '会员';
  String get permanent => isEnglish ? 'Lifetime' : '永久';
  String get noNotes => isEnglish ? 'No notes yet' : '暂无留言';
  String get prevPage => isEnglish ? 'Previous' : '上一页';
  String get nextPage => isEnglish ? 'Next' : '下一页';
  String pageOf(int page) => isEnglish ? 'Page $page' : '第 $page 页';
  String get posted => isEnglish ? 'Note submitted for review' : '留言已提交，等待审核';

  String get feedback => isEnglish ? 'Feedback barrage' : '意见反馈弹幕';
  String get feedbackHint =>
      isEnglish ? 'No login needed — send a short suggestion.' : '无需登录，欢迎留下建议或反馈。';
  String get feedbackPlaceholder => isEnglish ? 'Say something about the site…' : '说说你的建议…';
  String get sendFeedback => isEnglish ? 'Send' : '发送反馈';
  String get feedbackSent => isEnglish ? 'Feedback sent' : '反馈已提交';
  String get noFeedback => isEnglish ? 'No feedback yet' : '暂无反馈';

  String get faqHint => isEnglish
      ? 'Tap a question to expand. Most issues are caused by extraction paths or missing runtimes.'
      : '点击问题展开答案；多数运行问题与解压路径或运行库有关。';
  String get assistant => isEnglish ? 'Library assistant' : '库服小助手';
  String get assistantHint =>
      isEnglish ? 'Quick answers about resources, passwords and membership.' : '快速解答资源、解压码与会员相关疑问。';
  String get close => isEnglish ? 'Close' : '关闭';

  String get aboutDonate => isEnglish ? 'Donate' : '赞赏与支持';
  String get aboutAccount => isEnglish ? 'Official account' : '微信公众号';
  String get aboutMiniProgram => isEnglish ? 'Mini program' : '小程序';
  String get aboutDisclaimer => isEnglish ? 'Disclaimer' : '免责声明';
}
