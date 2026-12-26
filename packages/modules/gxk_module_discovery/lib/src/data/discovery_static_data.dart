import 'package:gxk_contracts/gxk_contracts.dart';

/// Static discovery assets that mirror the web front-end copy in
/// `docs/03-web-feature-analysis.md` §2.1.
///
/// Music links only use well-known service homepages or in-site placeholders
/// (`https://www.gxkgame.com/`) instead of inventing deep links that may be
/// unreachable; the actual site list can later be replaced by remote config.
abstract final class DiscoveryStaticData {
  /// 22 selectable game types for `GET /Game/recommend` (03 §2.1 `/game-recommend`).
  static const List<String> recommendTypes = <String>[
    '动作冒险',
    '动作游戏',
    '休闲益智',
    '模拟经营',
    '角色扮演',
    '绅士游戏',
    '策略游戏',
    '卡通可爱',
    '冒险解谜',
    '恐怖冒险',
    '射击游戏',
    '生存冒险',
    '即时战略',
    '格斗游戏',
    '体育竞技',
    '手机游戏',
    '弹幕射击',
    '赛车竞技',
    'Win移植',
    '索尼移植',
    'Switch移植',
    '其他',
  ];

  /// Four mood options for `GET /Game/recommend` (single choice).
  static const List<String> recommendMoods = <String>['轻松解压', '热血刺激', '烧脑策略', '剧情沉浸'];

  /// The 9 music navigation categories (03 §2.1 `/movies`).
  static const List<String> musicCategories = <String>[
    '综合听歌',
    '无损下载',
    '原创社区',
    '音效素材',
    '古典轻音乐',
    '论坛',
    '歌词',
    '播客',
    '格式转换',
  ];

  /// Representative entries for each of the 9 categories.
  ///
  /// Entries whose URL is `https://www.gxkgame.com/` are in-site placeholders
  /// used where the catalogue offers no stable public homepage; they never
  /// fabricate an external destination.
  static const List<MusicSite> musicSites = <MusicSite>[
    // 综合听歌
    MusicSite(
      name: '网易云音乐',
      url: 'https://music.163.com/',
      category: '综合听歌',
      description: '歌单、评论与个性化推荐',
    ),
    MusicSite(name: 'QQ音乐', url: 'https://y.qq.com/', category: '综合听歌', description: '正版曲库与排行榜'),
    MusicSite(
      name: '酷狗音乐',
      url: 'https://www.kugou.com/',
      category: '综合听歌',
      description: '综合在线听歌服务',
    ),
    MusicSite(
      name: '咪咕音乐',
      url: 'https://www.migu.cn/',
      category: '综合听歌',
      description: '运营商正版音乐平台',
    ),
    // 无损下载
    MusicSite(
      name: 'QQ音乐 · 无损专区',
      url: 'https://y.qq.com/n/ryqq/squareSong',
      category: '无损下载',
      description: '高品质音质歌曲入口（分类主页）',
    ),
    MusicSite(
      name: '网易云音乐 · 数字专辑',
      url: 'https://music.163.com/',
      category: '无损下载',
      description: '数字专辑与高解析音质（分类主页）',
    ),
    MusicSite(
      name: '无损音源导航（占位）',
      url: 'https://www.gxkgame.com/',
      category: '无损下载',
      description: '外链站点易变更，暂以站内页占位',
    ),
    // 原创社区
    MusicSite(
      name: '5sing 原创音乐',
      url: 'https://www.5sing.kugou.com/',
      category: '原创社区',
      description: '原创歌曲与翻唱社区',
    ),
    MusicSite(
      name: '哔哩哔哩 · 音乐区',
      url: 'https://www.bilibili.com/v/music/',
      category: '原创社区',
      description: '原创曲目与音乐共创',
    ),
    // 音效素材
    MusicSite(
      name: '爱给网',
      url: 'https://www.aigei.com/',
      category: '音效素材',
      description: '游戏音效、配乐与素材库',
    ),
    MusicSite(
      name: 'Freesound',
      url: 'https://freesound.org/',
      category: '音效素材',
      description: '开放授权声音素材社区',
    ),
    // 古典轻音乐
    MusicSite(
      name: '国家大剧院 · 古典音乐频道',
      url: 'https://www.chncpa.org/',
      category: '古典轻音乐',
      description: '古典演出与赏析入口（分类主页）',
    ),
    MusicSite(
      name: '网易云音乐 · 古典轻音乐',
      url: 'https://music.163.com/',
      category: '古典轻音乐',
      description: '按分类检索古典与轻音乐歌单（分类主页）',
    ),
    // 论坛
    MusicSite(
      name: '豆瓣音乐',
      url: 'https://music.douban.com/',
      category: '论坛',
      description: '唱片资料与乐评讨论',
    ),
    MusicSite(
      name: '百度贴吧 · 音乐',
      url: 'https://tieba.baidu.com/',
      category: '论坛',
      description: '音乐主题吧与资源交流（分类主页）',
    ),
    // 歌词
    MusicSite(
      name: '网易云音乐 · 歌词',
      url: 'https://music.163.com/',
      category: '歌词',
      description: '逐字歌词与歌词页（分类主页）',
    ),
    MusicSite(
      name: '歌词资源导航（占位）',
      url: 'https://www.gxkgame.com/',
      category: '歌词',
      description: '独立歌词站易失效，暂以站内页占位',
    ),
    // 播客
    MusicSite(
      name: '小宇宙',
      url: 'https://www.xiaoyuzhoufm.com/',
      category: '播客',
      description: '中文播客与音频节目',
    ),
    MusicSite(
      name: '喜马拉雅',
      url: 'https://www.ximalaya.com/',
      category: '播客',
      description: '有声书、播客与音频专栏',
    ),
    MusicSite(
      name: '荔枝 FM',
      url: 'https://www.lizhi.fm/',
      category: '播客',
      description: '音频社区与播客收录',
    ),
    // 格式转换
    MusicSite(
      name: 'CloudConvert',
      url: 'https://cloudconvert.com/',
      category: '格式转换',
      description: '在线音频与多媒体格式转换',
    ),
    MusicSite(
      name: 'Online Audio Converter',
      url: 'https://online-audio-converter.com/',
      category: '格式转换',
      description: '常见音频格式互转工具',
    ),
  ];

  /// Six FAQ entries mirroring 03 §2.1 `/faq`.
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

  /// Static home/discovery banner copy (03 §2.1 `/home` 轮播位).
  ///
  /// `imageUrl` and `articleId` are intentionally empty: no fabricated remote
  /// image or article id is invented; the home banner UI renders its gradient
  /// fallback and falls back to the discovery entry on tap.
  static const List<BannerItem> banners = <BannerItem>[
    BannerItem(title: '魔法 · 奇幻冒险新作速览', imageUrl: ''),
    BannerItem(title: '生化危机 9 · 生存恐怖来了', imageUrl: ''),
    BannerItem(title: '剑星 · 动作冒险精选', imageUrl: ''),
    BannerItem(title: '地平线 6 · 开放世界探索', imageUrl: ''),
  ];
}
