# 04 · Web → Desktop / Mobile 转换与模块功能划分规划

> 输入：`03-web-feature-analysis.md` 的 Web 端路由/功能/API 结论 + 当前 Flutter workspace（6 基础包 + 3 业务模块）。
> 目标：把 Web 36 条路由按「功能域」重新切分为适合桌面端与移动端的模块，给出每个模块的职责、路由、契约、依赖与分期实施计划。

## 1. 转换原则

| 维度 | Web（现状） | Desktop（macOS/Windows/Linux） | Mobile（Android/iOS） |
|---|---|---|---|
| 导航 | 顶部横向长菜单（14 项 + 头像） | 左侧持久 `NavigationRail`（一级 6 项）+ 顶部全局搜索/快捷指令；管理员展开「管理后台」二级侧栏 | 底部 5 Tab（首页 / 排行 / 专题 / 求资源 / 我的）；搜索固定在首页顶部 |
| 信息密度 | 多列网格 + 侧边筛选 + 表格 | 高密度：左筛选栏 + 网格列表（3–5 列）/ 数据表；右侧详情双栏 | 低密度：单列卡片、横向 Chips 筛选、无限滚动/分页 |
| 详情页 | 单栏滚动 + 底部 FAQ | 左：图集轮播 + 富文本介绍/配置；右：解压码卡、网盘链接卡、收藏、复制操作；支持右键复制/外链打开 | 单栏滚动：沉浸式图集 + Sliver 分区，底部固定操作条（收藏 / 复制解压码 / 网盘直达） |
| 平台专有 | — | 「游戏盒子 (Windows)」下载与版本检测（`/Game/box-download-links`）、管理后台、数据源采集、批量操作、快捷键、多窗口 | 分享、扫码、剪贴板、外部浏览器/网盘 App 跳转、Haptics、安全区；不做管理后台 |
| 支付 | 微信扫码（PC 弹二维码） | 显示二维码 + 轮询 `WechatPay/status`（用户手机扫码） | 优先唤起微信支付 App（需 SDK/服务端对接）或内嵌二维码 + 轮询 |
| 离线 | localStorage 少量缓存 | drift 缓存列表/详情/专题/推荐/收藏/下载记录，支持「离线缓存」标记 | 同上，弱网优先（地铁/出门场景） |
| 账户 | 顶部登录按钮 | 右上角账户菜单（个人中心/收藏/下载/打卡/退出） | 「我的」Tab 顶部用户卡 |

**边界原则（沿用现有架构）**

1. 业务模块之间**零直接依赖**，只依赖 `gxk_core` / `gxk_contracts` / `gxk_network` / `gxk_database` / `gxk_ui` / `gxk_l10n`。
2. 跨模块跳转只用 `*Navigator` 接口（从 GetIt 取）；跨模块取数只用 `*Repository` 接口。
3. 模块通过 `@InjectableInit.microPackage()` 暴露 `GxkModuleXxxPackageModule`；应用层按 core → database → network → 模块顺序汇总。
4. 平台差异通过**编译/装配差异**实现：`apps/desktop` 注册全部模块（含 `gxk_module_admin`）；`apps/mobile` 不注册 admin，页面布局层各自实现，共享同一套 provider/仓库逻辑。
5. 路由命名沿用现有风格（短横线/复数资源），Desktop 与 Mobile 共享同一路由名，由各自 shell（侧边栏/底部 Tab）决定展示顺序与显隐。

## 2. 目标信息架构

### 2.1 Desktop 一级导航（6 项 + 管理后台入口）

```
首页  /home          发现：今日更新、搜索、轮播、快捷入口、最新流、弹幕建议
游戏库 /games        全部 / 分类筛选 / 搜索 / 分页
发现  /discover      排行榜 · 游戏推荐 · 游戏专题 · 音乐导航（二级 Tab 或子路由）
社区  /community     求资源留言 · 常见问题 · 反馈
会员  /membership    打卡 · 抽奖/限时抽奖 · 激活码兑换 · 赞赏会员 · 我的收藏/下载记录
关于  /system        关于我们 · 去赞赏 · 游戏盒子下载
[管理后台] /admin/*  仅管理员显示：游戏列表 / 预发布 / 回收站 / 内容编辑 / 数据源 / 统计 / 专题 / 审核 / 激活码 / 订单 / 用户 / 设备
```

### 2.2 Mobile 底部 5 Tab

```
首页  /home          搜索 + 今日更新 + 分类 Chips + 最新流
发现  /discover      排行榜 / 游戏推荐 / 游戏专题 / 音乐导航 分段
求资源 /community    留言发布 + 列表；FAQ 入口
会员  /membership    打卡、抽奖、激活码、赞赏档位（或并入「我的」快捷宫格）
我的  /me            登录/资料、收藏、下载记录、打卡/抽奖/激活码入口、设置、关于、游戏盒子（PC 提示）
```

> Mobile 不出现「管理后台」；`/patch` 等数据源工具也属 desktop-only。

## 3. 模块划分（8 个业务模块 + 基础包扩展）

| # | 模块 | 类型 | 主要职责 | 关键页面（desktop / mobile） | 优先级 |
|---|---|---|---|---|---|
| 1 | `gxk_module_home`（改造） | 共享 | 首页聚合：今日更新数、轮播、快捷入口、最新游戏流、弹幕意见、全局搜索入口 | D: `/home`；M: Tab `/home` | P1 |
| 2 | `gxk_module_game`（改造） | 共享 | 游戏库列表（分类筛选/搜索/分页）、游戏详情（图集/配置/解压码/多网盘/收藏/下载日志/单游戏付费）、最近浏览 | D: `/games`, `/games/:articleId`；M: `/games`, `/games/:articleId` | P1 |
| 3 | `gxk_module_discovery`（新） | 共享 | 排行榜（今日/昨日/本月）、游戏推荐（类型×心情）、游戏专题（列表/专题详情）、音乐导航（外链） | D: `/discover/rank`, `/discover/recommend`, `/discover/topics`, `/discover/topics/:key`, `/discover/music`；M: Tab `/discover` 下各分段 | P1 |
| 4 | `gxk_module_community`（新） | 共享 | 求资源留言（发布/分页/置顶）、常见问题 FAQ、意见反馈弹幕、关于我们 | D: `/community/notes`, `/community/faq`, `/community/about`；M: Tab `/community`、`/faq`、`/about` | P2 |
| 5 | `gxk_module_auth`（扩展） | 共享 | 登录、注册（邮箱验证码）、找回密码、资料编辑、修改密码、退出 | D/M: `/login`, `/register`, `/forgot-password`, `/me/profile` | P1 登录态已有；P2 补注册/找回/资料页 |
| 6 | `gxk_module_membership`（新） | 共享 | 个人中心（资料/会员标识/到期）、每日打卡、积分抽奖、限时抽奖、激活码兑换、赞赏会员档位与支付二维码、订单记录、我的收藏、下载记录 | D: `/me/*`, `/membership/*`, `/system/support`；M: Tab `/me` + `/membership/*` | P2 |
| 7 | `gxk_module_admin`（新） | **desktop-only** | 管理后台 16 页：游戏列表管理、预发布/发布、回收站、文章新增/编辑（网盘解析、主图匹配）、数据源采集、统计、专题管理、留言审核、激活码生成/查询、支付订单、用户列表、设备列表、管理端资料 | D: `/admin/*`；M: 不注册 | P3 |
| 8 | `gxk_module_system`（新） | 共享 | 游戏盒子（Windows 客户端）介绍与下载、版本/下载地址、关于/免责声明、设置（主题/语言/缓存清理/关于） | D: `/system/game-box`, `/settings`；M: `/settings`（盒子页仅展示 PC 提示） | P2 |

**不做成模块的部分**

- `apps/desktop` / `apps/mobile` 的 shell：桌面侧边栏、窗口尺寸记忆、快捷键、托盘；移动底部导航、安全区、返回手势。属于组合根，保持"只组装不写业务"。
- `gxk_ui` 设计系统：现有主题 + 新增组件（`GxkGameCard` 桌面横向卡/移动竖向卡、`GxkSectionHeader`、`GxkStatChip`、`GxkLoadingView`/`GxkErrorView`/`GxkEmptyView` 已有）。

### 3.1 模块职责边界（对外契约）

| 模块 | Repository 契约（`gxk_contracts`） | Navigator 契约 | 依赖的外部接口 |
|---|---|---|---|
| home | `HomeRepository`（今日更新数、首页流复用 `GameRepository.fetchGames`、弹幕 `FeedbackRepository`） | `HomeNavigator`（toSearch/toDetail/toGameBox/toSupport） | Game/Catalog/Feedback |
| game | `GameRepository`（已有：list/detail/stats/notes/recent）+ 扩展 `CatalogRepository`（分类 `game-types`、搜索、专题筛选） | `GameNavigator`（openList/openDetail/openHot） | — |
| discovery | `DiscoveryRepository`（rank/recommend/topics/topicArticles/music links 静态资产） | `DiscoveryNavigator`（openTopic/openGame） | GameRepository（跳详情） |
| community | `CommunityRepository`（notes list/post、faq 静态、feedback submit） | `CommunityNavigator` | — |
| auth | `AuthRepository`（已有）+ `ProfileRepository`（saveUser/改密） | `AuthNavigator`（openLogin/openRegister/openForgot/openProfile） | — |
| membership | `MembershipRepository`（points-info/checkin/lottery/limited/redeem-code/activation-codes/paidList）`PaymentRepository`（member/game create/status/paidList/game-purchased）`FavoriteRepository`（favList/userfav/downList/saveDownloadLog） | `MembershipNavigator` | AuthTokenStore |
| admin（desktop） | `AdminRepository`（game-list/draft/recycle/save/update/sync、topicManage、noteAudit、activation-code、orders、users、devices、statistics、patch 数据源、fetchPanLink、box-download-links） | `AdminNavigator` | 所有读接口（组合引用） |
| system | `SystemRepository`（box-download-links、版本信息、清除缓存） | `SystemNavigator` | — |

> 接口统一放在 `gxk_contracts/lib/src/repositories/*.dart`，模型用 freezed（现有风格）；各模块用 `@Singleton(as: XxxRepository)` 注册实现。DI 顺序：core → database → network → auth → game → discovery → community → membership → home → system → admin → (apps)。

### 3.2 路由表（Desktop / Mobile）

| Web 路由 | Desktop 路由 | Mobile 路由 | 形态差异 |
|---|---|---|---|
| `/home`、`/home-v2` | `/home`（单页，融合旧版 Hero/快捷入口 + 新版信息流） | `/home` Tab | 桌面三区并列；移动纵向流 |
| `/gameList/:type?` | `/games`（query: `type`, `cateId`, `keyword`） | `/games` | 桌面左筛选栏；移动顶部 Chips |
| `/detail/:id?` | `/games/:articleId`（双栏） | `/games/:articleId`（单栏+底部操作条） | 布局差异，数据层共用 |
| `/search` | `/search`（桌面可内嵌在首页顶栏）+ `/games?keyword=` | 首页搜索框 → `/search` | — |
| `/rank` | `/discover/rank` | `/discover?tab=rank` | — |
| `/game-recommend` | `/discover/recommend` | `/discover?tab=recommend` | 桌面侧边筛选+网格；移动顶部多选 Chips |
| `/topic` | `/discover/topics` / `/discover/topics/:key` | `/discover?tab=topics` / `/topics/:key` | — |
| `/movies` | `/discover/music` | `/discover?tab=music` | 外链网格 |
| `/note` | `/community/notes` | `/community` | — |
| `/faq` | `/community/faq` | `/faq` | — |
| `/about` | `/system/about` | `/about` | — |
| `/support` | `/system/support`（或 `/membership/support`） | `/membership/support` | 桌面二维码居中；移动唤起支付/二维码 |
| `/game-box` | `/system/game-box`（含下载按钮/版本） | `/system/game-box`（PC 专属提示） | — |
| `/login` `/register` `/forgot-password` | 同名 | 同名 | 桌面居中卡片；移动全屏表单 |
| `/activate` `/checkin` `/lottery` `/limited-lottery` | `/membership/activate|checkin|lottery|limited-lottery` | 同左（从「我的」宫格进入） | — |
| `/person` `/favList` `/downlist` | `/me`、`/me/favorites`、`/me/downloads` | 「我的」Tab 内 | — |
| `/admin/*`、`/patch`、`/gameList`(管理) 等 16 页 | `/admin/...`（导航 rail 二级） | 不提供 | desktop-only |

## 4. Web 功能 → 模块映射矩阵

| Web 功能点（页面/组件） | 归属模块 | Desktop 呈现 | Mobile 呈现 | 备注 |
|---|---|---|---|---|
| 今日全站更新数 `todayCount` | home | 顶部统计卡 | 首页统计条 | 已有 API |
| 首页轮播/推荐位 | home | 横幅轮播（6 图） | 横向滑动卡片 | 静态/接口配置待定 |
| 弹幕意见征集 | community | 顶部弹幕条 + 输入 | 「求资源」Tab 顶部入口或首页条 | 需 `feedback` 接口 |
| 游戏流/分页 | game | 网格 + 页码 | 单列 / 无限滚动 | 复用 `/game/list`（pageSize 上限 20） |
| 分类（22+ 类） | game | 左侧折叠筛选 | 顶部横向 Chips + 全部筛选面板 | `/game/game-types` |
| 搜索 | game | 顶栏全局搜索（⌘/Ctrl+K）+ 结果页 | 首页搜索框 | `/game/list?keyword=` |
| 详情-图集/视频 | game | 左栏轮播 | 顶部 PageView | `contents` HTML 内图片 / 字段 |
| 详情-配置要求 | game | 左栏折叠卡 | 折叠分区 | 解析 `contents` HTML `h2/table` |
| 详情-解压码/网盘 | game | 右栏常驻卡（复制/打开） | 底部固定操作条 + Sheet | `code/downLink/downLinkKQ/downLinkXL` |
| 收藏/下载日志/最近浏览 | game | 详情按钮 + 个人中心列表 | 收藏图标 + 「我的」列表 | `userfav/favList/saveDownloadLog/downList` |
| 单游戏付费（1.98） | membership | 详情内付费卡（二维码+轮询） | 微信支付唤起/二维码 | `WechatPay/game/create|status`、`Game/game-purchased` |
| 排行榜三类 | discovery | 分栏 Top15 表格/卡片 | 分段 Tab 列表 | 已有 `/game/sta` |
| 推荐（类型×心情） | discovery | 左筛选 + 结果网格 + 换一批 | 顶部筛选面板 + 结果列表 | `GET /Game/recommend` |
| 专题列表/专题内文章 | discovery | 专题卡片网格 → 文章列表 | 专题 Chips → 文章列表 | `Game/topicList`、`topicArticleList` |
| 音乐导航 | discovery | 外链卡片网格（9 类） | 分类列表 → 外链 | 静态数据/远程配置 |
| 求资源留言/评论 | community | 左侧发布 + 列表 | 发布按钮 + 列表 | `noteList/saveNote` |
| FAQ | community | 左侧目录 + 右侧手风琴 | 折叠列表 | 静态内容 |
| 登录/注册/找回 | auth | 居中表单 + 顶部账户菜单 | 全屏表单 | 密码加密提交（已有） |
| 每日打卡 | membership | 卡片 + 连续天数 + 立即打卡 | 「我的」宫格 → 页面 | `UserActivity/checkin`、`points-info` |
| 积分抽奖/限时抽奖 | membership | 转盘/卡片 + 历史 | 移动全屏活动页 | `lottery`、`limited-time-lottery` |
| 激活码兑换 | membership | 输入框 + 说明 | 同左 | `redeem-code` |
| 赞赏会员（8/20/49 赞助币） | membership | 三档价格卡 + 二维码 + 轮询 | 订阅卡 + 微信支付 | `WechatPay/member/create|status` |
| 支付订单 | membership(admin) | 订单列表（admin） | 不展示 | `WechatPay/paidList` |
| 关于/赞赏码/公众号 | system | 关于页 | 关于页 | 静态资源 |
| 游戏盒子下载 | system | 下载按钮 + 版本 + 更新日志（`box-download-links`） | 仅介绍 + 「请在 PC 端体验」 | `Game/box-download-links` |
| 推荐页/列表页「游戏荒」入口 | home/discovery | 顶栏按钮 | 首页卡片 | 复用路由 |
| 管理：游戏列表/发布/回收站/编辑 | admin | 数据表 + 筛选 + 批量操作 + 表单 | — | 16 页完整保留 |
| 管理：数据源（沙克/xdgame） | admin | 工具页（采集/批量入库/清缓存） | — | `/patch` |
| 管理：专题/审核/激活码/订单/用户/设备/统计 | admin | 数据表 + 图表（统计） | — | `/admin/*` |

## 5. 网络层与数据层扩展规划

### 5.1 API 模块（`packages/gxk_network/lib/src/api/`，Retrofit）

| 文件 | 覆盖端点 | 阶段 |
|---|---|---|
| `game_api.dart`（已有） | list/detail/getDetailById/sta/todayCount/noteList/topicList | 已接入 |
| `auth_api.dart`（已有） | login/register/sendRegisterCode/sendResetCode/resetPassword | 已接入 |
| `catalog_api.dart`（新） | `game/game-types`、`Game/recommend`、`Game/topicArticleList`、`Game/articleTopics` | P1 |
| `interaction_api.dart`（新） | `game/saveNote`、`game/updateNote`、`game/userfav`、`game/favList`、`game/saveDownloadLog`、`game/fetchUrl`、`Game/fetchPanLink`、`Game/game-purchased` | P1–P2 |
| `activity_api.dart`（新） | `UserActivity/points-info|checkin|lottery|limited-time-lottery|redeem-code|activation-codes|generate-codes|users|statistics` | P2 |
| `pay_api.dart`（新） | `WechatPay/member/create`、`WechatPay/game/create`、`WechatPay/status`、`WechatPay/paidList`、`Game/box-download-links` | P2 |
| `admin_api.dart`（新） | `game/save`、`updateData`、`updateSwitchData`、`sync-to-new`、`draft-list`、`deletedList`、`saveDeleted`、`deleteDeleted`、`Game/saveTopic|deleteTopic|addTopicArticle|removeTopicArticle`、`admin/{id}/{type}`、`auth/saveUser` | P3 |
| `community_api.dart`（新） | 反馈弹幕/意见提交（接口路径待抓包确认；前端 `config-*.js` 文案暗示独立反馈存储） | P2 |

DTO 沿用 freezed；字段仍由 `FieldDecryptInterceptor` 统一解密；管理端写操作按接口要求对密码等字段用 `FieldCipher.encrypt`。

### 5.2 数据库扩展（`packages/gxk_database`，drift）

| 表 | 字段（示意） | 用途 |
|---|---|---|
| `cached_games`（已有） | + `tags`, `articleType`, `downCount` 等可扩展列 | 列表/详情缓存 |
| `favorites`（新） | `articleId` PK, `title`, `categoryName`, `addedAt` | 离线收藏夹（与远端 `favList` 同步） |
| `download_logs`（已有） | 已有 articleId/title/action/createdAt | 最近下载记录、离线留存 |
| `checkin_records`（新） | `date` PK, `pointsAwarded` | 打卡状态缓存（离线判断今日是否已打卡） |
| `orders_cache`（新） | `orderId`, `type`, `status`, `amount`, `createdAt` | 订单离线快照 |
| `topics_cache`（新） | `topicKey`, `name`, `count`, `updatedAt` | 专题离线列表 |
| `search_histories`（已有） | — | 最近搜索 |

## 6. 分期实施计划

### M0 · 已完成（基座 + 最小闭环）
- workspace：6 基础包 + 3 模块 + 2 应用；network（Dio+拦截器+Retrofit+freezed）、FieldCipher、drift、riverpod、slang、flutter_gen、injectable micro-package；18 测试。
- 页面：首页（真实热门榜）、游戏列表（分页/搜索）、详情（富文本 HTML + 解压码 + 网盘链接）、登录（加密密码提交）。
- 工程化：git 初始化（4 阶段提交）、flutter_secure_storage 持久化 token、SQLite 3.51.3 随包编译（`third_party/sqlite`）、macOS 资源跨包打包修复。

### P1 · 内容消费闭环（desktop + mobile 同步交付）
| 模块 | 交付 |
|---|---|
| game | 分类筛选（`game-types`）、详情图集/配置分区、收藏/下载日志、最近浏览、单游戏付费提示位、搜索页 |
| discovery | 排行榜（今日/昨日/本月 Tab）、专题列表+专题文章、游戏推荐、音乐导航 |
| home | 首页改版：今日更新数、快捷入口（手游/软件/专题/FAQ/盒子）、最新流、轮播 |
| system | 关于/FAQ 静态页、游戏盒子页（含 `box-download-links`） |
| 契约/网络/数据库 | `catalog_api`、`templates_cache` 等表；新增 Repository/Navigator 并注册 DI |
| 验收 | 两个 app 均可完成「首页→分类→详情→复制解压码/打开网盘」全链路；离线可看已缓存详情；`flutter analyze` 0；新增单测/集成测试绿 |

### P2 · 用户与运营闭环
| 模块 | 交付 |
|---|---|
| auth | 注册页（邮箱验证码）、找回密码页、资料编辑/改密 |
| membership | 个人中心、打卡、积分抽奖、限时抽奖、激活码兑换、赞助会员档位+支付状态轮询、我的收藏/下载记录、订单快照 |
| community | 求资源留言（发布需登录+审核提示）、FAQ 全量、意见反馈弹幕 |
| 网络/存储 | `activity_api`、`pay_api`、`community_api`；`checkin_records`/`favorites`/`orders_cache` |
| 验收 | 打卡/抽奖/兑换调用真实接口并正确回显（未登录引导、错误提示）；会员支付二维码可展示并轮询；收藏/下载记录与远端一致 |

### P3 · Desktop 独占管理后台
| 模块 | 交付 |
|---|---|
| admin | 16 页：游戏列表（搜索/筛选/CRUD/同步）、预发布（单篇+批量发布）、回收站、文章编辑（网盘解析、主图匹配）、数据源（沙克/xdgame/移植/清缓存）、统计（7/30/90/180/365 天）、专题管理（增删改/批量加入移出）、留言审核、激活码生成/查询、订单、用户、设备、管理端资料 |
| 网络/契约 | `admin_api`（全部写接口）、`AdminRepository`；`gxk_module_admin` 仅在 `apps/desktop` 的 DI 汇总中注册 |
| 验收 | 管理员账号登录后可见后台入口；至少游戏列表/编辑/审核/激活码/统计 5 条主链路可用；非管理员不可见且接口 403 有统一 `AppFailure`；普通桌面用户体积/路由无影响（懒加载） |

### P4 · 体验打磨
- Desktop：⌘/Ctrl+K 全局搜索、右键菜单（复制解压码/打开链接）、窗口尺寸位置记忆、系统托盘、详情独立窗口（可选）、快捷键。
- Mobile：底部操作条、下拉刷新、图片缓存、分享、扫码进入详情/兑换、Haptics。
- 通用：i18n（zh-CN/en）补全；离线缓存策略（TTL/SWR）；骨架屏；性能（列表虚拟化/图片压缩）；深色模式细节；可访问性。
- 验收：两平台核心路径帧率/内存达标；断网/弱网提示与回退符合预期。

## 7. 风险与注意事项

| 风险 | 说明 | 应对 |
|---|---|---|
| 管理端接口鉴权 | 管理端写接口未见签名，仅 Bearer token；管理员角色判定方式未验证（推断为 `isAdmin`） | 保留 401/403 映射；测试账号联调后再开放后台入口 |
| 支付合规 | 会员/单游戏为第三方微信支付，需商户资质与回调/轮询 | 不在客户端做支付凭据校验；只轮询服务端 `status` |
| 内容合规 | 站内含成人向资源（绅士游戏），应用商店审核可能受限 | 发布前做分级/过滤开关；企业内部或非商店渠道分发 |
| 部分接口路径/字段未抓包 | 反馈弹幕、音乐导航、部分 admin 接口仅见文案/片段 | 每接一个 API 先抓真实请求（`gxk_api.js raw`）验证参数与响应 |
| `pageSize` 服务端钳制 20 | 大列表需按页拉取 | 桌面列表用分页/虚拟滚动；不做一次全量拉取 |
| 字段加密覆盖面 | 部分字段明文/密文混合、不同路由行为不同 | 继续依赖 `FieldCipher.deepDecrypt`（解不开原样返回）；新字段补充测试向量 |
| 账号安全存储 | 已用 flutter_secure_storage（macOS 用 legacy keychain）；移动端 Keystore/Keychain | 保持 `AuthTokenStore` 抽象；不落明文日志 |
| 平台构建差异 | macOS Debug 在当前执行环境需禁用 App Sandbox 才能启动（环境禁止 `sandbox_apply`）；Release 保持 sandbox | 仅在 Debug entitlements 临时移除；正常 macOS 环境应恢复 `com.apple.security.app-sandbox` |

## 8. 当前代码 → 规划映射（从哪里开始改）

| 规划项 | 现有落点 | 动作 |
|---|---|---|
| 模块组装与路由合并 | `apps/desktop|mobile/lib/app/app_router.dart`、`bootstrap/di.dart` | 新增模块后按序追加 `ExternalModule(...)` 与 `AppModule` |
| 契约 | `packages/gxk_contracts/lib/src/repositories/*`、`navigation/*`、`models/*` | 新增 `DiscoveryRepository`、`CommunityRepository`、`MembershipRepository` 等 |
| 网络 | `packages/gxk_network/lib/src/api/*`、`dto/*` | 新增 api/dto 文件并导出 |
| 数据 | `packages/gxk_database/lib/src/tables/*`、`daos/*` | 新增表并 `build_runner` 迁移（schemaVersion+1） |
| 业务 | `packages/modules/gxk_module_*` | 按 §3 新建模块骨架（contracts 依赖 + router + navigator + provider + pages） |
| 设计 | `packages/gxk_ui/lib/src/widgets/*` | 抽 `GameCard`（游戏模块内已有）到共享或增加桌面/移动双形态组件 |
| 文档 | `docs/*` | 本文与 03 为后续 PR 的范围依据 |
