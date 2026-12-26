# 03 · Web 端功能分析（gxkgame.com/home → 全站）

> 分析对象：`https://gxkgame.com/home` 及站内全部路由。
> 证据来源：站点入口 `assets/index-C7TUAGbb.js`（React Router 路由表、布局/菜单配置）、69 个页面 chunk 的界面文案与 API 路径字面量、以及对 `/home`、`/home-v2`、`/rank`、`/topic`、`/game-recommend`、`/game-box`、`/detail/:id`、`/note`、`/faq`、`/support`、`/movies`、`/patch`、`/gameList/2` 的渲染 DOM 抓取（2026-12-26）。
> 标注「推断」的条目来自前端代码/文案，未用管理员账号登录验证。

## 1. 技术形态

| 项 | 结论 |
|---|---|
| 技术栈 | React 18 + Ant Design（`antd-B76gsgIB.js` 1.26 MB）+ React Router（`component:"/pages/..."` 路由表）+ Vite 代码分割（113 个 chunk） |
| 渲染 | SPA；首屏 `#root` 内联 loading；`/version.json` + `app-version` meta 做版本更新检测 |
| 接口 | 同源 `/api`，ASP.NET Core，`{code,message,data}` 信封；AES-256-CBC 字段级加密（见 `01-api-analysis.md`） |
| 布局 | 3 套 layout：`PCmall`（前台）、`auth.admin`（管理后台，`hideInMenu`）、`auth.login`（登录/注册/活动页，居中卡片） |
| 终端倾向 | 站点为 PC 宽屏设计：多列卡片、侧边筛选、表格后台；无原生移动端适配（`index.html` 仅设 viewport） |

## 2. 路由总表（36 条，来自 index.js 路由表）

### 2.1 前台 `PCmall`（14 页）

| 路由 | 页面组件 | 功能要点（页面文案实证） |
|---|---|---|
| `/` | → 重定向 `/home` | — |
| `/home` | `pages/home` | 旧版首页：Hero + 搜索 + 「今日全站更新 +N 款」+ 轮播位（魔法/生化危机9/剑星/地平线6）+ 快捷入口（今日、手游更新库、软件资源更新库、游戏专题、常见问题）+ 置顶「游戏盒子客户端」卡 + 最新/重磅上新/全部免费分页列表（实测 823 页）+ 反馈弹幕（无需登录、审核展示） |
| `/home-v2` | `pages/home-v2` | 新版信息流：16 个分类 emoji 图标导航 + 实时时间/日期 + 搜索 + 纯列表流（封面、标题、分类标签、相对时间）+ 分页，无 Hero |
| `/search` | `pages/search` | 关键词搜索（结果列表，复用列表组件） |
| `/gameList/:type?` | `pages/admin/game-list`（复用作前台列表） | 分类浏览：全部/动作冒险/动作游戏/休闲益智/模拟经营/角色扮演/绅士游戏/策略游戏/卡通可爱/冒险解谜/恐怖冒险/射击游戏/生存冒险/即时战略/格斗游戏/体育竞技/手机游戏/弹幕射击/赛车竞技/Win移植/索尼移植/Xbox移植/任天堂经典/Switch移植/Switch模拟/其他；顶部「游戏荒？试试这里」推荐入口 |
| `/detail/:id?` | `pages/game-detail` | 轮播图（6 张）、富文本介绍、系统配置（最低/推荐）、`展开/收起`、置顶/新游/更新标记、解压码（`复制解压码` 按钮 + 密码提示）、百度/夸克/迅雷链接、`加入收藏夹`、`先下载到本地再解压` 警示、单游戏付费解锁（1.98 元，仅部分资源）、问题反馈、公众号/小程序保存提示、常见问题速查（运行库、中文路径、解压密码、报错） |
| `/note` | `pages/note` | 求资源专栏：发表留言（需审核）+ 最新评论 100 条（游客可读、含站长回复） |
| `/about` | `pages/about` | 关于我们 + 赞赏码 + 公众号 + 小程序 |
| `/support` | `pages/support` | 「去赞赏」落地页：包月 8 赞助币 / 季度 20 / 永久 49 三档会员权益 + 微信扫码支付 + 「普通用户仍可通过小程序看广告免费获取」说明 |
| `/rank` | `pages/rank` | 小站今日 / 昨日 / 本月热度榜（各 Top 15，含下载量） |
| `/game-recommend` | `pages/game-recommend` | 游戏推荐：类型多选（22 类）+ 此刻心情单选（轻松解压/热血刺激/烧脑策略/剧情沉浸）+ 生成推荐/换一批，未选则全库随机 |
| `/topic` | `pages/topic` | 游戏专题：15 个专题 / 1079 篇游戏（D加密-虚拟机 151、真人影游 182、绅游 335、生化系列 12、格斗游戏 39、R星出品 8、竞速 53、VR 81、刺客信条 10、最终幻想 17、孤岛惊魂 7、使命召唤 20、多人游戏 133…），专题内文章列表 |
| `/game-box` | `pages/game-box` | Windows「更新库盒子」宣传与下载落地页（本机游戏库管理、游戏商城、个人中心、无边框双主题、自动更新、托盘常驻、本地原子写入） |
| `/faq` | `pages/faq` | 常见问题手风琴 6 篇（解压、通用报错、运行库+DirectX、无法运行汇总、中文设置、steam_api64.dll）+ 库服小助手浮层 |
| `/movies` | `pages/movies` | 「音乐资源导航」：51 个站点 / 9 个分类（综合听歌、无损下载、原创社区、音效素材、古典轻音乐、论坛、歌词、播客、格式转换），外链跳转 |
| `/patch` | `pages/admin/patch` | 数据源自动录入工具（沙克数据源 / xdgame 数据源 / xdgame 移植数据源 / 清除缓存）——挂在 `PCmall` 布局下，实际是管理能力 |

### 2.2 登录/活动 `auth.login`（7 页）

| 路由 | 功能 |
|---|---|
| `/login` | 用户名/邮箱 + 密码登录；密码 AES 加密后提交（见 01 文档）；失败提示「登录失败！」 |
| `/register` | 用户名(3–50) + 邮箱验证码(6 位) + 密码(≥6) + 确认密码 |
| `/forgot-password` | 邮箱验证码重置密码 |
| `/activate` | 激活码兑换会员（`XXXX-XXXX-XXXX`，一次性，需登录） |
| `/checkin` | 每日打卡：+1 积分，连续打卡额外奖励；展示当前积分/连续天数/今日状态；未登录引导 |
| `/lottery` | 积分抽奖：首次免费，之后 15 积分/次；奖池 3/7/15/30 天会员时长 |
| `/limited-lottery` | 限时活动抽奖（每日一次，1–5 天会员或 1–5 积分，活动页写明 2026-02-12 ~ 2026-02-28） |

### 2.3 管理后台 `auth.admin`（16 页 · `hideInMenu`，非管理员不可见）

| 路由 | 页面 | 功能要点 |
|---|---|---|
| `/gameList/:type?` | game-list | 游戏列表管理：关键字搜索、操作类型（百度/夸克/付费）、添加、编辑、同步、批量同步 |
| `/draftList/:type?` | draft-list | 预发布列表：单篇/批量发布，发布结果统计（成功/失败篇数） |
| `/recycleBin` | recycle-bin | 回收站：已删除文章、批量删除、确认删除 |
| `/sta` | statistic | 数据统计：昨日概览 + 近 7/30/90/180/365 天（打卡人数、抽奖次数、注册人数、下载次数） |
| `/admin/:id?/:type?` | article-edit | 文章新增/编辑：网盘链接+提取码智能解析、主图自动匹配、Cookie 抓取、游戏视频/截图、版本介绍、批量录入 |
| `/favList` | fav-list | 收藏记录列表（按名称/类型/时间查询） |
| `/downlist` | down-game-list | 下载记录：用户 ID/下载时间/是否移动端/网盘类型 |
| `/userList` | user-list | 用户列表：会员状态、永久会员、到期时间、搜索（用户名/邮箱/ID） |
| `/deviceList` | device-list | 设备/客户端在线状态：设备 ID、客户端版本、最后心跳、在线/离线统计 |
| `/patch` | patch | 数据源采集入库（沙克 / xdgame / xdgame 移植 / 清缓存） |
| `/person` | person | 个人中心（管理端视角）：基本资料、账号、昵称、邮箱、积分与活动（打卡/抽奖/兑换激活码） |
| `/activation-code-manage` | activation-code-manage | 批量生成激活码：3/7/15/30 天四类，每类 1–10000 条 |
| `/activation-code-list` | activation-code-list | 激活码使用查询：按激活码/时长/状态/使用用户筛选 |
| `/paidList` | paid-list | 支付订单：全部/会员/单游戏/通用，订单号、文章/商品、金额、支付时间 |
| `/noteAudit` | note-audit | 留言/意见审核：通过展示 / 撤销展示，按类型/关键字过滤 |
| `/topicManage` | topic-manage | 专题管理：增删改、排序、文章批量加入/移出专题、查询文章所属专题 |

> 管理页与 `/patch` 的字段/操作来自前端文案，权限判定方式（是否仅 `isAdmin`）未登录验证。

## 3. 导航与角色

- **前台顶部导航**（`index-gJXYyEFb.js`）：首页 / Switch / 游戏专题 / 软件专区 / 手游专区 / 求资源 / 关于我们 / 去赞赏(`→/support`) / 排行榜 / 游戏盒子 / NEW 角标 / 搜索 / 打卡 / 登录(注册) / 退出登录。
- **用户菜单**（`index-DqPW9Pt7.js` 个人中心侧栏）：基本资料、我的收藏、下载记录、尊贵的永久会员/赞赏 VIP 与到期时间；管理员额外出现「首页统计、游戏列表、预发布列表、回收站、下载列表、用户列表、设备人数、自动录入、专题管理、激活码管理、激活码列表、购买列表、留言审核」。
- **角色**：
  - 游客：可浏览全部内容、搜索、排行榜、专题、推荐、留言、意见弹幕、音乐导航；下载需查看解压码/网盘（部分资源引导小程序或登录）。
  - 登录用户：收藏、下载记录、打卡、抽奖、激活码兑换、个人资料、留言归属。
  - 赞助会员（30 天 / 90 天 / 永久）：全站直链、优先解答等权益；单游戏付费（1.98 元）解锁部分资源。
  - 管理员：全部后台页面 + `/patch` 数据源工具。

## 4. 接口能力地图（从前端字面量提取）

| 域 | 端点（去掉 `/api` 前缀） | 用途 |
|---|---|---|
| 内容 | `GET /game/list`、`GET /game/{id}`、`GET /game/getDetailById`、`GET /game/sta`、`GET /game/todayCount`、`GET /game/game-types`、`GET /game/draft-list`、`GET /game/deletedList`、`GET /game/downList` | 列表/详情/榜单/今日新增/分类/草稿/回收站/下载记录 |
| 搜索/推荐 | `GET /game/list?keyword=`、`GET /Game/recommend`、`GET /Game/topicList`、`GET /Game/topicArticleList`、`GET /Game/articleTopics` | 搜索、推荐、专题 |
| 互动 | `GET /game/noteList`、`POST /game/saveNote`、`POST /game/updateNote`、`GET /game/favList`、`POST /game/userfav`、`POST /game/saveDownloadLog`、`POST /game/fetchUrl` | 留言/收藏/下载日志/直链获取 |
| 用户 | `POST /auth/login`、`/register`、`/sendRegisterCode`、`/sendResetCode`、`/resetPassword`、`/saveUser`、`GET /auth/userInfo` | 账号体系（密码加密提交） |
| 活动 | `POST /UserActivity/checkin`、`/lottery`、`/limited-time-lottery`、`/redeem-code`、`GET /UserActivity/points-info`、`/activation-codes`、`/generate-codes`、`/users`、`/statistics` | 打卡、抽奖、激活码、积分、用户/统计 |
| 支付 | `POST /WechatPay/member/create`、`/game/create`、`GET /WechatPay/status`、`/paidList`、`GET /Game/game-purchased` | 会员/单游戏下单、订单查询、已购校验 |
| 管理 | `POST /game/save`、`/game/updateData`、`/game/updateSwitchData`、`/game/sync-to-new`、`/game/saveDeleted`、`/game/deleteDeleted`、`/Game/saveTopic`、`/Game/deleteTopic`、`/Game/addTopicArticle`、`/Game/removeTopicArticle`、`/Game/saveDeleted`、`POST /admin/{id}/{type}`、`/Game/box-download-links`、`/Game/fetchPanLink` | 内容 CRUD、专题维护、数据源、盒子下载地址、网盘链接抓取 |

> 现有 Flutter 工程已接入其中的 `/game/list`、`/game/{id}`、`/game/getDetailById`、`/game/sta`、`/game/todayCount`、`/game/noteList`、`/Game/topicList` 以及 `/auth/login|register|sendRegisterCode|sendResetCode|resetPassword`。

## 5. 现状差距（Web vs 当前 Flutter 原型）

| 能力 | Web | 当前 app |
|---|---|---|
| 首页 | 旧/新两版、今日更新数、轮播、弹幕 | 精简版：今日热门前 5 + 最近缓存 |
| 列表 | 分类/分页/搜索/同步 | 基础分页 + 关键词搜索（无分类筛选 UI） |
| 详情 | 轮播、配置、解压码、多网盘、收藏、付费、反馈、FAQ | 富文本图文、解压码复制、多网盘链接、收藏未落库（仅 API 定义） |
| 排行/专题/推荐 | 完整 3 套 | 仅排行（`/game/sta`）；专题接口未接页面；推荐无 |
| 社区/内容 | 留言、FAQ、关于、音乐导航、游戏盒子 | 无 |
| 用户 | 注册/找回/登录/资料/收藏/下载记录 | 登录/注册/找回（Repository 已有），无资料/收藏/记录页 |
| 运营 | 打卡、积分抽奖、限时抽奖、激活码、会员支付、订单 | 无 |
| 管理 | 16 页后台 + 数据源采集 | 无 |
