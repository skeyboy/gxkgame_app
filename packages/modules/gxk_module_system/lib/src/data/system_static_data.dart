/// Static copy for the Windows game-box landing page and the about/support
/// fallback content. Assets such as donation / official-account QR codes are
/// not bundled yet, so placeholders are shown instead.
abstract final class SystemStaticData {
  static const String boxName = '更新库盒子';
  static const String boxPlatform = 'Windows 10 / 11 (64-bit)';
  static const String boxVersionHint = '版本信息以官方下载页为准';

  /// Headline features collected from the `/game-box` marketing page.
  static const List<String> boxFeatures = <String>[
    '本机游戏库管理：统一整理已下载资源，快速检索与启动',
    '游戏商城：浏览最新收录与专题推荐',
    '个人中心：同步会员状态、收藏与下载记录',
    '无边框双主题：浅色 / 深色自由切换，贴合桌面风格',
    '自动更新：增量检查更新，无需手动替换文件',
    '托盘常驻：最小化到系统托盘，随时呼出',
    '本地原子写入：缓存与配置原子落盘，避免异常中断损坏数据',
  ];

  static const String aboutIntro =
      '游戏更新库是一个非官方的单机游戏资源整理与索引站，提供游戏库、榜单、专题、'
      '玩家留言与 Windows 客户端「更新库盒子」等信息服务。';
  static const String aboutDonate = '赞赏码用于支持站点服务器与维护；赞赏会员可解锁全站直链与优先解答。';
  static const String aboutOfficialAccount = '关注微信公众号，获取每日更新推送与客户端发布公告。';
  static const String aboutMiniProgram = '微信小程序可用于查看广告免费获取资源，普通用户同样能使用基础功能。';
  static const String aboutDisclaimer =
      '本站为非官方资源整理站，不托管任何游戏文件；所有资源均来自公开网络，'
      '仅供个人学习与研究，请在下载后 24 小时内删除。';

  /// Sponsorship tiers shown when `MembershipNavigator` is unavailable.
  static const List<({String title, int coins, String benefit})> supportTiers =
      <({String title, int coins, String benefit})>[
        (title: '包月会员（30 天）', coins: 8, benefit: '全站直链 + 优先解答'),
        (title: '季度会员（90 天）', coins: 20, benefit: '全站直链 + 优先解答'),
        (title: '永久会员', coins: 49, benefit: '长期全站直链 + 优先解答'),
      ];
}
