import 'package:gxk_contracts/gxk_contracts.dart';

/// Static community assets mirroring the web front-end copy in
/// `docs/03-web-feature-analysis.md` §2.1 (`/faq`, `/note`, `/about`).
///
/// Kept local so the community module never imports another feature module;
/// [CommunityRepositoryImpl] prefers `DiscoveryRepository.fetchFaqs()` from
/// GetIt whenever that contract is registered.
abstract final class CommunityStaticData {
  /// Six FAQ entries used when `DiscoveryRepository` is unavailable.
  static const List<FaqItem> faqs = <FaqItem>[
    FaqItem(
      question: '游戏下载后如何解压？',
      answer:
          '请先下载完整分卷并放在同一文件夹，再用最新版 WinRAR 或 7-Zip 解压；'
          '建议关闭中文路径与杀毒软件实时防护，解压密码见游戏详情页的「解压码」。'
          '手机端请先把压缩包转存到网盘 App 再解压，避免浏览器直接解压导致分卷缺失。',
      category: '解压',
    ),
    FaqItem(
      question: '打开游戏时提示通用报错怎么办？',
      answer:
          '先看报错窗口的提示文本：若提示缺少 DLL、无法定位程序输入点，通常是运行库不全；'
          '若提示路径或权限错误，请把游戏移到纯英文目录并以管理员身份运行；'
          '若双击无反应，可先查看游戏目录内的启动说明或错误日志。',
      category: '通用报错',
    ),
    FaqItem(
      question: '运行库和 DirectX 需要怎么安装？',
      answer:
          '建议安装 Visual C++ 运行库（2005–2022 全版本 x64/x86）、.NET Runtime，'
          '以及 DirectX End-User Runtime / DirectX 12 运行组件；'
          '安装后重启电脑再启动游戏。若仍提示 d3dx9_43.dll、msvcp140.dll 等缺失，'
          '可运行游戏目录或运行库合集包中的修复工具。',
      category: '运行库 + DirectX',
    ),
    FaqItem(
      question: '游戏无法运行的常见原因汇总',
      answer:
          '依次排查：1) 安装目录或用户名含中文/特殊字符；2) 杀毒软件误删破解或启动文件；'
          '3) 运行库、DirectX、显卡驱动过旧；4) 系统版本不满足最低要求；'
          '5) 压缩包未完整解压或分卷缺失；6) 需要管理员权限或关闭全屏优化。',
      category: '无法运行汇总',
    ),
    FaqItem(
      question: '游戏没有中文或如何设置中文？',
      answer:
          '先在游戏启动器或 Options / Settings → Language 中选择简体中文；'
          '若列表没有中文，可查看详情页是否附带汉化补丁或语言包，并按说明复制到指定目录；'
          '部分游戏还需要把系统区域设置为中文（Beta: 使用 Unicode UTF-8 可选）后重启。',
      category: '中文设置',
    ),
    FaqItem(
      question: '提示缺少或找不到 steam_api64.dll 怎么办？',
      answer:
          '确认压缩包已完整解压且杀毒软件没有隔离 steam_api64.dll；'
          '把该文件放回游戏根目录（与 exe 同级），必要时从同类正版运行组件或游戏附带文件中恢复；'
          '同时安装 VC++ x64 运行库、重启电脑后再以管理员身份启动游戏。',
      category: 'steam_api64.dll',
    ),
  ];

  /// Quick answers shown in the 「库服小助手」 overlay on the FAQ page.
  static const List<FaqItem> assistantTips = <FaqItem>[
    FaqItem(
      question: '找不到想玩的游戏？',
      answer: '可以在「求资源留言」中发表想玩的游戏名称，留言经审核后展示，站长会择机回复。',
      category: '求资源',
    ),
    FaqItem(question: '解压密码在哪里？', answer: '每款游戏的解压码显示在游戏详情页的「解压码」卡片中，可一键复制。', category: '解压'),
    FaqItem(question: '普通用户如何获取资源？', answer: '普通用户仍可通过小程序看广告免费获取；赞赏会员则享有更稳定的下载体验。', category: '会员'),
  ];

  /// Static copy for `/community/about` — no fabricated QR image URLs.
  static const String aboutIntro =
      'gxkgame 是一个非官方的游戏资源整理与分享小站，汇集 PC / 手机游戏资源、'
      '专题推荐、排行榜与常见问题速查。站点内容仅供个人学习与交流，'
      '请支持正版，下载后 24 小时内删除。';

  static const String aboutDonate =
      '赞赏码图片待接入：可在「赞赏会员」页查看微信扫码赞助档位（包月 8 / 季度 20 / 永久 49 赞助币）。'
      '赞赏用于服务器与带宽维护，普通用户仍可通过小程序看广告免费获取资源。';

  static const String aboutOfficialAccount =
      '微信公众号「gxkgame」：用于发布更新公告、新游速览与常见问题推送，'
      '公众号二维码图片待接入。';

  static const String aboutMiniProgram =
      '小程序说明：在微信中搜索同名小程序，可查看资源与通过看广告免费获取；'
      '小程序码图片待接入。';
}
