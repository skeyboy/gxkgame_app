# 06 · 项目整体架构与工程原理

> 对象：`gxkgame_app`（gxkgame.com 非官方多端客户端，Flutter pub workspace）。
> 内容：从系统上下文、包拓扑、依赖规则、四层架构，到 DI 组合根、启动时序、网络/存储/状态/路由/本地化、代码生成与测试门禁的**完整工程化架构说明**；每条设计给出「原理 — 结构 — 约束 — 验证」。
> 路由专题的逐文件、逐条 URL 映射见 [`07-routing-architecture.md`](07-routing-architecture.md)；本文 §9 给出其架构摘要与核心图。
> 基线：当前 `main`，17 个 workspace 成员，15 个测试目标 188 个用例全绿，`flutter analyze` 零问题。

---

## 目录

0. [文档地图与阅读方式](#0-文档地图与阅读方式)
1. [系统上下文与全景](#1-系统上下文与全景)
2. [工程原则](#2-工程原则)
3. [依赖结构：包拓扑、规则与倒置点](#3-依赖结构包拓扑规则与倒置点)
4. [四层架构与一条请求的生命周期](#4-四层架构与一条请求的生命周期)
5. [基础设施包原理](#5-基础设施包原理)
6. [业务模块：标准分层与模块清单](#6-业务模块标准分层与模块清单)
7. [依赖注入与组合根](#7-依赖注入与组合根)
8. [启动与装配时序](#8-启动与装配时序)
9. [路由子系统架构摘要](#9-路由子系统架构摘要)
10. [横切关注点](#10-横切关注点)
11. [构建、代码生成与工具链](#11-构建代码生成与工具链)
12. [测试与质量工程](#12-测试与质量工程)
13. [架构决策记录（ADR）](#13-架构决策记录adr)
14. [质量属性与权衡](#14-质量属性与权衡)
15. [已知风险与演进路线](#15-已知风险与演进路线)
16. [附录](#16-附录)

---

## 0. 文档地图与阅读方式

| 文档 | 回答的问题 | 与本文关系 |
|---|---|---|
| `01-api-analysis.md` | 服务端 API 的加密/解密方式、端点与字段 | 本文 §5.2/§5.3 的上游依据 |
| `02-architecture.md` | 最初的 workspace 架构方案 | 本文的早期版本；包划分保留，路由/DI/测试细节以本文为准 |
| `03-web-feature-analysis.md` | Web 端信息架构与能力地图 | 模块拆分的需求来源 |
| `04-desktop-mobile-module-plan.md` | Web → 桌面/移动的模块规划与分期 | §6 模块清单的来源 |
| `05-routing-optimization.md` | 路由优化的落地与实机验证记录 | §9 的实现记录 |
| **`06-architecture-principles.md`（本文）** | **整体架构、依赖规则、原理与工程约束** | 总纲 |
| `07-routing-architecture.md` | 路由子系统的逐文件、逐 URL、逐时序细节 | 本文 §9 的展开 |

阅读路径建议：

- **新加入的工程师**：§1 → §2 → §3 → §4 → §8，先建立「代码该放哪、依赖能指向谁、启动发生了什么」的心智模型；再按需读 §5/§6/§9。
- **要改代码/加页面/加模块**：§3.3 规则 → §6.1 模块分层 → §7 DI → §11 生成物 → §12 门禁 → `07` §11 checklist。
- **做架构评审**：§2、§3.4、§9、§13、§14、§15。

---

## 1. 系统上下文与全景

### 1.1 上下文图（C4-L1）

```mermaid
flowchart LR
    U["用户<br/>桌面端 / 移动端"] -->|"操作、输入邮箱密码"| APP["gxkgame_app<br/>Flutter 多端客户端"]
    APP -->|"HTTPS JSON<br/>字段级 AES-256-CBC 密文"| API["gxkgame.com /api<br/>GET/POST 接口"]
    API -->|"明文信封 + 加密字段<br/>密文/明文双路由"| APP
    OS["操作系统<br/>Android · iOS · macOS · Windows · Linux"] -->|"gxk:// 或 https://gxkgame.com/... 深链"| APP
    APP -->|"外部浏览器 / 分享链接"| WEB["gxkgame.com 网站"]
    APP -->|"本地持久化：SQLite(drift) + 安全存储"| DISK["设备存储<br/>应用支持目录 / Keychain·Keystore"]
    subgraph SRC["仓库内第三方"]
        SQLITE["third_party/sqlite/sqlite3.c<br/>随包编译源码"]
    end
    APP -.->|"build hook 编译进应用"| SQLITE
```

外部依赖只有两个协议面：**HTTP API**（唯一远端数据源）与 **OS 深链**（唯一外部入口）。Web 端只作为功能对照与链接形态对照，客户端不嵌 WebView 承载业务。

### 1.2 容器/组件全景图（C4-L2）

```mermaid
flowchart TB
    subgraph APPS["应用层 apps/（组合根 + 外壳）"]
        direction LR
        D["apps/desktop<br/>GxkDesktopApp · GxkDesktopShellPage<br/>AutoTabsRouter + NavigationRail · 8 模块"]
        M["apps/mobile<br/>GxkMobileApp · GxkMobileShellPage<br/>AutoTabsRouter · 7 模块"]
    end

    subgraph MODULES["业务模块层 packages/modules/ × 8"]
        direction LR
        HOME["home<br/>首页"]
        GAME["game<br/>列表·详情·热榜·搜索"]
        DISC["discovery<br/>发现·排行·专题·音乐"]
        COMM["community<br/>社区·FAQ·关于"]
        MEMB["membership<br/>签到·抽奖·激活·个人"]
        AUTH["auth<br/>登录·注册·找回·资料"]
        SYS["system<br/>关于·支持·游戏盒·设置"]
        ADMIN["admin（仅桌面）<br/>管理后台 18 页"]
    end

    subgraph RUNTIME["共享运行时"]
        ROUT["gxk_routing<br/>ExternalRouter · DeepLinkService · 守卫"]
    end

    subgraph PLATFORM["平台基础包"]
        CTR["gxk_contracts<br/>模型 · 仓库接口 · 导航/路由契约"]
        NET["gxk_network<br/>Dio + 拦截器 + Retrofit API + DTO"]
        DB["gxk_database<br/>drift + DAO"]
        UI["gxk_ui<br/>主题 · 通用组件 · 资源"]
        L10N["gxk_l10n<br/>slang 多语言"]
        CORE["gxk_core<br/>FieldCipher · AuthTokenStore · AppFailure · PagedResult · DI"]
    end

    D --> MODULES
    M --> MODULES
    D --> RUNTIME
    M --> RUNTIME
    MODULES --> CTR
    RUNTIME --> CTR
    MODULES --> NET
    MODULES --> DB
    MODULES --> UI
    MODULES --> L10N
    MODULES --> CORE
    NET --> CORE
    CTR --> CORE
    RUNTIME --> CORE
```

### 1.3 仓库坐标：17 个 workspace 成员

根 `pubspec.yaml` 用 pub workspace 统一解析依赖（单一 `pubspec.lock`、`resolution: workspace`、Dart SDK `^3.12.0`）。

| # | 路径 | 角色 | 依赖 Flutter | 说明 |
|---|---|---|---|---|
| 1 | `packages/gxk_core` | 共享内核（纯 Dart） | 否 | `FieldCipher`/`FieldCryptoSpec`、`AuthTokenStore` 抽象、`AppFailure`、`PagedResult`、日期解析、`GxkCoreModule` |
| 2 | `packages/gxk_contracts` | 契约包 | 是（freezed/auto_route 类型） | 领域模型（freezed）、Repository 接口、8 个 Navigator 接口、`AppRoutePaths`、路由契约（`routing/` 纯 Dart 值语义）、`AppModule` |
| 3 | `packages/gxk_routing` | 路由运行时 | 是（`flutter/foundation`） | `ExternalRouter`、`DeepLinkService`、`CallbackRouteAuthGuard`、`GxkRouting.install` |
| 4 | `packages/gxk_network` | 网络层（纯 Dart） | 否 | `Dio` 装配、认证/解密/错误三拦截器、9 个 Retrofit API、DTO |
| 5 | `packages/gxk_database` | 本地库 | 是 | drift 数据库、7 张表、5 个 DAO、`GxkDatabaseModule` |
| 6 | `packages/gxk_ui` | UI 基础 | 是 | `GxkTheme`、通用组件（`GameCard`、`SectionHeader`、`StatChip`、状态视图）、`flutter_gen` 资源 |
| 7 | `packages/gxk_l10n` | 国际化 | 是 | `zh-CN` / `en` 两份 slang 词条、生成 `Strings`/`AppLocale` |
| 8 | `packages/modules/gxk_module_home` | 业务模块 | 是 | 首页（Tab 根 `/`） |
| 9 | `packages/modules/gxk_module_game` | 业务模块 | 是 | 游戏库、详情、热榜、搜索（4 页） |
| 10 | `packages/modules/gxk_module_discovery` | 业务模块 | 是 | 发现、排行、推荐、专题、专题文章、音乐（6 页） |
| 11 | `packages/modules/gxk_module_community` | 业务模块 | 是 | 社区、笔记、FAQ、关于（4 页） |
| 12 | `packages/modules/gxk_module_membership` | 业务模块 | 是 | 个人中心、收藏、下载、订单、签到、抽奖、限定抽奖、激活、支持（9 页） |
| 13 | `packages/modules/gxk_module_auth` | 业务模块 | 是 | 登录、注册、忘记密码、资料（4 页） |
| 14 | `packages/modules/gxk_module_system` | 业务模块 | 是 | 关于、支持、游戏盒、设置（4 页） |
| 15 | `packages/modules/gxk_module_admin` | 业务模块 | 是 | 管理后台（18 页），**仅 desktop 注册** |
| 16 | `apps/desktop` | 桌面应用 | 是 | macOS/Windows/Linux；`AutoTabsRouter` + `NavigationRail` 外壳；8 模块 |
| 17 | `apps/mobile` | 移动应用 | 是 | Android/iOS；`AutoTabsRouter` + `NavigationBar` 外壳；7 模块（无 admin） |

顶层还有 `third_party/sqlite/`（SQLite 合并源码，随应用固定版本编译）、`docs/`、`analysis_options.yaml`、`pubspec.lock`。

---

## 2. 工程原则

下表 10 条是仓库中**可检查**的设计原则；「违反后果」一列是评审时的判定依据，而非口号。

| # | 原则 | 在本仓库的体现 | 违反后果 |
|---|---|---|---|
| P1 | **依赖单向、逐层收敛** | 应用 → 模块/运行时 → 契约 → 核心；模块互不依赖 | 循环依赖、无法裁剪（admin 进 mobile） |
| P2 | **契约优先，接口与实现分居** | 接口/模型放 `gxk_contracts`，实现放模块 `data/`、`navigation/`；`@Singleton(as: 接口)` 绑定 | 调用方被迫依赖实现包，模块耦合 |
| P3 | **依赖倒置（DIP）** | `RouteServiceLocator`、`RouteAuthGuard`、`AppLinkSource`、`XxxNavigator`、`AuthTokenStore` 均为抽象，由外层注入 | 无法单测、无法替换、启动期强耦合 |
| P4 | **组合根唯一** | 只有 `apps/*/lib/bootstrap/` 知道「有哪些模块、按什么顺序装配」；模块不知道自己被哪个应用使用 | 平台差异散落进模块 |
| P5 | **平台差异收敛在外壳** | Tab/Rail、深链、数据库目录、安全存储适配都在应用层或运行时层；模块路由表与 Navigator 平台无关 | 页面里出现 `Platform.isAndroid` 分叉 |
| P6 | **未受信任输入必须在入口拦截** | 外部 URL 一律走 `ExternalRouter` 归一化→解析→守卫→派发；应用内深链由 `deepLinkBuilder` 让路 | 站外链接绕过登录/角色校验、白屏 |
| P7 | **失败显式化、收敛为单一错误模型** | 传输层 → `AppFailure`（`timeout/network/unauthorized/business/parse`）；路由 → sealed `RouteOpenResult`；契约解析 → sealed `RouteResolution` | 各层自造异常类型，UI 分支爆炸 |
| P8 | **生成物即代码，但不入库** | `.gitignore` 排除 `*.g.dart/*.freezed.dart/*.gr.dart/*.module.dart/*.config.dart`；同步后逐包 `dart run build_runner build` | 生成物冲突、过期生成物掩盖错误 |
| P9 | **清单必须可验证** | 路由表 ↔ URL spec 双清单、模块 id、invoker 可解析、精确路径反查均由测试强制 | 「加了页面忘了契约」上线后才暴露 |
| P10 | **默认安全与最小数据暴露** | 密码同 cipher 加密后发送；令牌存系统安全存储；DB 落应用支持目录而非文稿目录；后台路由禁外部深链 | 明文口令、令牌入普通文件、隐私目录暴露 |

---

## 3. 依赖结构：包拓扑、规则与倒置点

### 3.1 包级依赖图

实线为 `pubspec.yaml` 直接依赖；为可读性省略全部包都依赖的 `gxk_core` 连线（单独在网络/契约处标注）。

```mermaid
flowchart BT
    CORE["gxk_core<br/>（纯 Dart）"]
    CTR["gxk_contracts"]
    RT["gxk_routing"]
    NET["gxk_network<br/>（纯 Dart）"]
    DB["gxk_database"]
    UI["gxk_ui"]
    L10["gxk_l10n"]
    MODS["8 × gxk_module_*"]
    APPS["apps/desktop · apps/mobile"]

    CORE --> CTR
    CORE --> RT
    CORE --> NET
    CORE --> DB
    CORE --> MODS

    CTR --> RT
    CTR --> MODS
    CTR --> APPS

    UI --> MODS
    L10 --> MODS
    NET --> MODS
    DB --> MODS

    RT --> APPS
    NET --> APPS
    DB --> APPS
    UI --> APPS
    L10 --> APPS
    MODS --> APPS
```

依赖矩阵（行 → 列，✓ = 允许直接依赖）：

| 包 ↓ / 依赖 → | core | contracts | routing | network | database | ui | l10n | modules | apps |
|---|---|---|---|---|---|---|---|---|---|
| `gxk_core` | — | | | | | | | | |
| `gxk_contracts` | ✓ | — | | | | | | | |
| `gxk_routing` | ✓ | ✓ | — | | | | | | |
| `gxk_network` | ✓ | | | — | | | | | |
| `gxk_database` | ✓（隐式，无直接 import 契约） | | | | — | | | | |
| `gxk_ui` | | | | | | — | | | |
| `gxk_l10n` | | | | | | | — | | |
| `gxk_module_*` | ✓ | ✓ | 仅 admin 不依赖 | 按需 | 按需 | ✓ | ✓ | **✗ 模块间禁止** | |
| `apps/*` | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ | ✓ 全部已注册模块 | — |

事实校验要点：

- `gxk_core`、`gxk_network` 的 `pubspec.yaml` **不声明 Flutter**（纯 Dart，可用 `dart test` 级别运行）。
- `gxk_database` 依赖 `drift / drift_flutter / sqlite3 / sqlite3_flutter_libs / path_provider / get_it / injectable / flutter`；不依赖 `gxk_contracts`（只存缓存记录，不认识领域模型——映射在各模块 `data/*_mapper.dart` 完成）。
- `gxk_routing` 只依赖 `gxk_contracts`、`get_it`、`app_links`、`flutter`；**不依赖任何 `gxk_module_*`，源码也不引用任何业务契约类型**（`AuthRepository`、`AuthNavigator` 只出现在契约层的默认守卫实现与两端组合根）。
- 8 个模块的 `pubspec.yaml` 中没有任何 `gxk_module_*` 互相引用；`gxk_module_auth` 额外依赖 `gxk_network`、`flutter_secure_storage`、`freezed_annotation`；`gxk_module_membership` 额外依赖 `gxk_network`、`gxk_database`、`freezed_annotation`。
- `apps/mobile` 的依赖清单里**没有** `gxk_module_admin`；`apps/desktop` 有。裁剪在「依赖 + DI 注册 + 路由合并」三处同时成立。
- `gxk_routing` 被两端应用依赖（`main.dart` 用 `DeepLinkService`、`bootstrap.dart` 用 `GxkRouting`），不被任何模块依赖。

### 3.2 依赖规则（架构守卫）与反模式

| 规则 | 允许 | 禁止 | 当前由什么保证 |
|---|---|---|---|
| R1 模块隔离 | 模块依赖 `gxk_contracts` 接口 | 模块 A `import 'package:gxk_module_B/...'` | `pubspec` 人工评审 + 模块测试独立运行（若引用即编译失败） |
| R2 运行时隔离 | `gxk_routing` 依赖契约与定位抽象 | `import 'package:gxk_module_auth/...'` 等 | 包依赖本身不允许（pubspec 无声明）；守卫通过组合根注入的 `RouteAuthGuard` 抽象，默认实现 `SessionRouteAuthGuard` 在 `gxk_contracts` |
| R3 契约纯净 | `gxk_contracts/lib/src/routing/**` 只做相对 import | 在 `routing/` 内 import Flutter / GetIt / auto_route | 代码评审；`route_contracts_test` 纯 Dart 运行（`packages/gxk_contracts` 测试无需 WidgetsBinding） |
| R4 页面不认识外壳 | 页面 `context.router.push` 到本模块或 `pushRoutePath` | 页面里判断平台、拼装 Shell、直接改 `stack` | 外壳测试 + 评审 |
| R5 跨模块跳转走 Navigator | 注入 `XxxNavigator` 或 `pushRoutePath(router, AppRoutePaths.x)` | 跨模块 `push(OtherModuleRoute(...))` | 模块间无编译依赖，写不出来 |
| R6 错误类型统一 | 仓库只抛 `AppFailure`（或领域模型） | 把 `DioException` 泄漏到 Provider/页面 | `guardGxkApi` + `GxkErrorInterceptor` + 网络测试 |
| R7 应用不写业务 | `apps/*` 只有 `app/`、`bootstrap/` | 应用内放业务页面/仓库 | 目录评审；所有页面来自模块 |

### 3.3 四处依赖倒置（DIP）点

| # | 抽象（契约包/核心包） | 实现（由谁提供） | 调用方 | 测试替身方式 |
|---|---|---|---|---|
| D1 | `RouteServiceLocator`（`get<T>` / `isRegistered<T>`） | `GetItRouteServiceLocator`（`gxk_routing`） | 路由 invoker 闭包 | 实现该接口的内存 Map 即可（`external_router_test` 即如此） |
| D2 | `RouteAuthGuard`（`gxk_contracts`） | `SessionRouteAuthGuard`（契约层，读 `AuthRepository`）；`CallbackRouteAuthGuard`（运行时，供组合根注入） | `ExternalRouter` | 测试实现接口或传 `CallbackRouteAuthGuard` |
| D3 | `AppLinkSource` | `AppLinksSource`（`app_links`） | `DeepLinkService` | `FakeAppLinkSource` 用 `StreamController` 驱动 |
| D4 | `AuthTokenStore` / `XxxRepository` / `XxxNavigator` / `AppModule` | 模块内 `@Singleton(as: ...)` 实现类 | 网络拦截器、页面 Provider、运行时、应用 | GetIt 注册替身或 `ProviderScope.overrides` |

> D4 是规模最大的一类：**接口在契约包，实现在模块，绑定在 DI**。它使「应用裁剪（mobile 无 admin）」「单测不启动整机」「未来替换实现（如 mock 后端）」成为同一机制。

---

## 4. 四层架构与一条请求的生命周期

### 4.1 四层职责矩阵

| 层 | 代表包 | 输入 | 输出 | 不允许做 |
|---|---|---|---|---|
| L4 应用装配层 | `apps/*` | OS 事件、启动 | 路由表、DI 容器、外壳、深链生命周期 | 业务逻辑、页面实现 |
| L3 模块层 | `gxk_module_*` | 页面交互、深链 invoker | 页面、Provider、仓库实现、Navigator 实现、`RouteUrlSpec` | 依赖其他模块、直接读 `Dio`（经 API 注入） |
| L2 运行时层 | `gxk_routing` | 外部 URL、AppModule 列表 | `RouteOpenResult`、注册表单例 | 解析页面、依赖具体模块 |
| L2' 基础运行时 | `gxk_network` / `gxk_database` | `Dio` 配置、DAO 调用 | DTO、`AppFailure`、SQLite 行 | 认识领域模型（由模块 mapper 转换） |
| L1 契约层 | `gxk_contracts` / `gxk_core` | — | 接口、值对象、纯函数 | 依赖 GetIt 实现、依赖 Flutter UI |

### 4.2 一条请求穿过所有层的时序（首页列表为例）

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant UI as HomePage / GameListPage
    participant RV as Riverpod Provider (gameListProvider)
    participant REPO as GameRepositoryImpl
    participant GD as guardGxkApi
    participant API as GameApi（Retrofit 代理）
    participant DIO as Dio + Interceptors
    participant SRV as gxkgame.com /api
    participant DAO as GameCacheDao（drift）

    U->>UI: 打开首页/切换分类
    UI->>RV: ref.watch(gameListProvider(query))
    RV->>REPO: fetchGames(query)
    REPO->>GD: guardGxkApi { api.fetchGameList(...) }
    GD->>API: fetchGameList(page, pageSize, keyword, cateId, type)
    API->>DIO: HTTP GET /game/list?...
    DIO->>DIO: AuthInterceptor.onRequest<br/>若有 token 附加 Authorization: Bearer
    DIO->>SRV: HTTPS 请求
    SRV-->>DIO: 200 JSON（部分字段为密文）
    DIO->>DIO: FieldDecryptInterceptor.onResponse<br/>cipher.deepDecrypt(body)（深度遍历）
    DIO-->>API: 明文 JSON
    API-->>GD: GameListEnvelopeDto（freezed + json）
    GD-->>REPO: DTO（传输错误已在 GD/拦截器映射为 AppFailure）
    REPO->>REPO: code != 0 → throw AppFailure.business
    REPO->>REPO: DTO → GameSummary（mapper，领域模型）
    REPO->>DAO: upsertSummaries(records, now)
    REPO-->>RV: GameListResult(items, page, totalCount, fromCache: false)
    RV-->>UI: AsyncValue.data → 渲染
    Note over REPO,DAO: 若任一步抛 AppFailure 且允许回退（无关键词、第 1 页）：<br/>读 DAO 最近缓存 → fromCache: true；空缓存则 rethrow
    UI-->>U: 展示列表（缓存命中时显示缓存态）
```

错误路径：拦截器 `onError` 先把 `DioException.error` 归一化为 `AppFailure`；`guardGxkApi` 再兜底 `DioException` 与解析异常；仓库只处理「业务码 + 缓存回退」，最终 Provider 暴露 `AsyncValue.error(AppFailure)`，页面用 `AppFailure` 的类别渲染错误视图。

---

## 5. 基础设施包原理

### 5.1 `gxk_core`（共享内核，纯 Dart）

| 文件 | 组件 | 原理与约束 |
|---|---|---|
| `crypto/field_crypto_spec.dart` | `FieldCryptoSpec.gxkgame` | 逆向得到的固定 key(32B)/iv(16B) Base64 常量；机器可读版本在 `docs/data/crypto-spec.json` |
| `crypto/field_cipher.dart` | `FieldCipher`（`@lazySingleton`） | AES-256-CBC + PKCS#7（PointyCastle）。`encrypt` 对空串特判：PKCS#7 需补整块 16 字节 `0x10`，而 `PaddedBlockCipherImpl.process()` 不接受空输入，故直接 CBC 加密填充块；`decrypt` 解密失败返回原串；`deepDecrypt` 递归 Map/List，把「能成功解密的字符串」替换为明文，密文以外原样保留。因 IV 固定，加密是确定性的（同明文同密文） |
| `auth/auth_token_store.dart` | `AuthTokenStore` 抽象 | `accessToken`（同步读，供拦截器）、`saveToken/clearToken`、`restore()`（默认 no-op，供启动时恢复持久令牌） |
| `result/app_failure.dart` | `AppFailure` sealed/工厂 | 统一错误：`timeout`、`network`、`unauthorized`、`business(code, message)`、`parse` 等；`toString` 面向诊断 |
| `result/paged_result.dart` | `PagedResult` | 通用分页结果容器 |
| `util/gxk_date_parser.dart` | 日期解析 | 兼容服务端多种日期字符串格式 |
| `di/core_module.dart` | `GxkCoreModule` + `@InjectableInit.microPackage()` | 提供 `FieldCryptoSpec` 并让本包生成 `GxkCorePackageModule` |

边界：不依赖 Flutter、不依赖其他 `gxk_*` 包；`FieldCipher` 依赖 `injectable` 注解但可在纯 Dart 测试中直接 `FieldCipher(FieldCryptoSpec.gxkgame)` 构造。

### 5.2 `gxk_contracts`（契约层）

`gxk_contracts` 是全仓库的「共同语言」，分五组：

| 分组 | 目录 | 内容 | 依赖 |
|---|---|---|---|
| 领域模型 | `lib/src/models/` | `auth_models`、`catalog_models`、`game_models`、`community_models`、`membership_models`、`admin_models`（freezed 值对象） | `freezed_annotation` |
| 仓库接口 | `lib/src/repositories/` | `auth`、`profile`、`favorite`、`feedback`、`game`、`catalog`、`discovery`、`community`、`membership`、`payment`、`system`、`admin` 12 个 Repository 抽象 | 模型 |
| 导航契约 | `lib/src/navigation/` | `app_navigators.dart`（8 个 `XxxNavigator` 接口）、`app_route_paths.dart`（`AppRoutePaths` 常量 + 拼接 helper）、`route_path_resolver.dart`（`resolveRouteByPath` / `pushRoutePath`） | `auto_route`（仅后两个文件） |
| 路由契约 | `lib/src/routing/` | `ParamCodec` 族、`RouteParamSpec`/`RouteArgs`、`RouteMetadata`、`RouteResolution`/`RouteFailureReason`、`RouteUrlSpec`/`RouteContributor`/`RouteServiceLocator`/`RouteInvoker`、`RouteUrlRegistry`、`RouteLinkNormalizer` — **7 个文件全部为纯 Dart，只做相对 import** | 无 |
| 模块契约 | `lib/src/module/app_module.dart` | `AppModule { moduleId, routes, routeContributor }` | `auto_route`（`AutoRoute` 类型）+ `routing/route_url_spec.dart` |

边界说明（易误解点）：整包因 `AppModule.routes`、`route_path_resolver.dart` 及 freezed 生成代码声明了 `auto_route` 与 `flutter`，所以「`gxk_contracts` 是纯 Dart 包」的说法不准确；准确表述是「**`routing/` 子目录是与框架无关的纯值语义；整包是带 auto_route 类型与 freezed 模型的共享契约包**」。这也解释了为什么它放在 `gxk_core` 之上、不反向依赖任何运行库。

### 5.3 `gxk_network`（网络与解密管线，纯 Dart）

**装配（`GxkNetworkModule`，`@lazySingleton`）**：

- `GxkApiConfig`：`baseUrl` 默认 `https://gxkgame.com/api`，可 `--dart-define=GXK_API_BASE_URL=...` 覆盖；`connectTimeout 15s`、`receiveTimeout 30s`。
- `gxkDio(config, cipher, tokenStore)`：单一 `Dio` 实例，`responseType: json`，按固定顺序挂载 3 个拦截器。
- 9 个 Retrofit 接口作为单例：`GameApi`、`AuthApi`、`CatalogApi`、`InteractionApi`、`ActivityApi`、`PayApi`、`AdminApi`、`CommunityApi`（以及其工厂生成的 `_XxxApi` 实现）。

**拦截器链（顺序即语义）**：

```mermaid
flowchart LR
    REQ["Repository 调用 Retrofit API"] --> A["AuthInterceptor.onRequest<br/>tokenStore.accessToken 非空 →<br/>Authorization: Bearer &lt;token&gt;"]
    A --> NET["HTTPS 发送"]
    NET --> RSP["响应 200 JSON"]
    RSP --> B["FieldDecryptInterceptor.onResponse<br/>data 为 Map/List → cipher.deepDecrypt(data)<br/>（逐字段尝试解密，解不开保留原文）"]
    B --> C["进入 Retrofit 反序列化 → DTO"]
    NET -. "网络/Dio 异常" .-> E["GxkErrorInterceptor.onError<br/>DioException.copyWith(error: mapped AppFailure)"]
    E --> GD["guardGxkApi 重抛 AppFailure"]
    C --> OK["Repository 校验 code == 0<br/>否则 throw AppFailure.business"]
```

| 拦截器 | 钩子 | 关键行为 | 设计理由 |
|---|---|---|---|
| `AuthInterceptor` | `onRequest` | 有 token 时写入 `Authorization`；已带 `Bearer ` 前缀则不重复加 | 令牌在核心包是抽象，拦截器不认识 auth 模块 |
| `FieldDecryptInterceptor` | `onResponse` | 仅当 `data is Map || List` 时 `deepDecrypt` | 服务端「部分字段密文、信封明文」；解密前置到反序列化前，DTO 层只见明文；明文路由天然透传 |
| `GxkErrorInterceptor` | `onError` | `DioExceptionType` → `AppFailure`：超时类→`timeout`；连接错误→`network`；HTTP 401→`unauthorized`；404→`network('资源不存在 (404)')`；其它 badResponse→`network('服务异常 (HTTP xxx)')`；cancel→`network('请求已取消')`；证书/未知→`network(message)`；`transformTimeout`→`timeout` | 页面/仓库只需要面对一种错误类型 |

**`guardGxkApi`（`api_guard.dart`）**：执行 `Future<T> Function()`：

1. `on AppFailure` → 原样重抛；
2. `on DioException` → 若 `e.error is AppFailure` 则带原栈重抛之，否则包成 `AppFailure.network(e.message ?? '网络连接失败')`；
3. 其它异常 → `AppFailure.parse('数据解析失败: $e')`。

协作关系：拦截器负责「请求加头 / 响应解密 / 错误归一」，`guardGxkApi` 负责「调用包装与兜底」，Repository 负责「业务码判定、DTO→领域映射、缓存回退」。

### 5.4 `gxk_database`（本地持久化，drift + SQLite）

- `GxkDatabase`（`@lazySingleton`）：`driftDatabase(name: 'gxk_game', native: DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory))`。
  - **为什么不用默认目录**：`drift_flutter` 默认 `getApplicationDocumentsDirectory`，macOS 落到 `~/Documents`，首次写入触发系统「访问文稿」授权框且缓存暴露在用户文稿目录；改为 `getApplicationSupportDirectory` 后落在 `~/Library/Application Support/<bundleId>/gxk_game.sqlite`（桌面端实测无弹窗、无授权框）。
- 7 张表：`cached_games`、`favorite`（`favorites`）、`checkin_records`、`download_logs`、`orders_cache`、`search_histories`、`topics_cache`。
- 5 个 DAO：`GameCacheDao`、`FavoriteDao`、`CheckinDao`、`OrdersCacheDao`、`TopicsCacheDao`，统一通过注入的 `GxkDatabase` 单例获取（保证全应用一个 drift executor，避免多实例告警）。
- 领域映射不在数据库层：表记录 ↔ 领域模型由各模块 `data/*_mapper.dart` 完成（`toCacheRecord` / `toSummary` 等扩展方法），因此 `gxk_database` 不依赖 `gxk_contracts`。
- 无网络时的降级由仓库层决定（见 §10.4）：`GameRepositoryImpl` 在首页列表失败时读 `GameCacheDao.recentGames` 返回 `fromCache: true`。

### 5.5 `gxk_ui` 与 `gxk_l10n`

| 包 | 内容 | 原理 |
|---|---|---|
| `gxk_ui` | `GxkTheme.light()/dark()`、`GameCard`、`SectionHeader`、`StatChip`、状态视图（加载/空/错误）、`lib/gen/assets.gen.dart` | 只提供无状态的展示件与设计令牌；不持有业务状态；`flutter_gen` 静态资源访问 |
| `gxk_l10n` | `lib/i18n/zh-CN.i18n.json`、`en.i18n.json` → 生成 `strings.g.dart` / `strings_zh_CN.g.dart` / `strings_en.g.dart` | slang 在 build 期生成强类型 `Strings` 与 `AppLocale`；应用根 `TranslationProvider` 包裹 `MaterialApp`；页面用 `context.t` 访问，语言切换触发重建；启动时 `LocaleSettings.useDeviceLocale()` 失败回退 `zhCn` |

### 5.6 `gxk_routing`（摘要）

详见 `07`。架构要点：`GxkRouting.install(getIt, modules, authGuard)` 聚合模块 `routeSpecs` 成 `RouteUrlRegistry` → `ExternalRouter`（归一化 → 解析 → 守卫 → invoker）→ `DeepLinkLauncher` → `DeepLinkService`；包内不 import 任何业务模块与业务契约类型，守卫抽象与会话默认实现在 `gxk_contracts`，由组合根注入；守卫策略由 `RouteMetadata` 声明（详见 §9）。

---

## 6. 业务模块：标准分层与模块清单

### 6.1 标准模块内部结构

8 个模块遵循同一目录模板（以 `gxk_module_membership` / `gxk_module_game` 为参照）：

```mermaid
flowchart TB
    subgraph PKG["packages/modules/gxk_module_X"]
        direction TB
        PUB["lib/gxk_module_x.dart（桶文件，导出契约实现、模块类、Navigator 等）"]
        subgraph SRC["lib/src/"]
            MOD["gxk_module_x.dart<br/>GxkModuleX implements AppModule<br/>@Singleton()"]
            subgraph DIL["di/"]
                DINJ["module_injection.dart<br/>@InjectableInit.microPackage()"]
                DIM["module_injection.module.dart（生成）<br/>GxkModuleXPackageModule"]
            end
            subgraph DATA["data/"]
                REPO["*_repository_impl.dart<br/>@Singleton(as: XxxRepository)"]
                MAP["*_mapper.dart<br/>DTO/记录 ↔ 领域模型"]
                STATIC["*_static_data.dart（如社区/系统/发现的静态内容）"]
            end
            subgraph NAV["navigation/"]
                NIMPL["*_navigator_impl.dart<br/>@Singleton(as: XxxNavigator)"]
            end
            subgraph ROUTING["routing/"]
                CONTRIB["*_route_contributor.dart<br/>implements RouteContributor"]
            end
            subgraph ROUTER["router/"]
                MR["*_module_router.dart<br/>@AutoRouterConfig<br/>extends RootStackRouter"]
                GR["*.gr.dart（生成）<br/>XxxRoute 类"]
                RP["*_route_paths.dart（模块私有路径）"]
            end
            subgraph PRES["presentation/"]
                PAGES["pages/*.dart"]
                STATE["state/*_providers.dart / *_controller.dart"]
                WIDGETS["widgets/ · utils/ · l10n/（模块内标签与解析）"]
            end
        end
        PUB --> MOD
        DINJ --> DIM
        DIM --> MOD
        DIM --> REPO
        DIM --> NIMPL
        MOD --> MR
        MOD --> CONTRIB
        MR --> GR
        GR --> PAGES
        PAGES --> STATE
        STATE --> REPO
        REPO --> MAP
        NIMPL --> MR
        CONTRIB --> NIMPL
    end
    CTR["gxk_contracts<br/>接口 / 模型 / Navigator / AppRoutePaths"]
    DATA -.实现.-> CTR
    NAV -.实现.-> CTR
    ROUTING -.实现.-> CTR
    CTR -.消费.-> PUB
```

各目录的职责边界：

| 目录 | 只做 | 不做 |
|---|---|---|
| `router/` | 声明本模块页面到路径的映射（`AutoRoute(page: XxxRoute.page, path: ...)`），生成 `XxxRoute` 类 | 不挂载到 `MaterialApp`，不被应用直接 import |
| `routing/` | 把页面能力描述为 `RouteUrlSpec`（pattern、参数、invoker、`RouteMetadata`） | 不写页面、不做守卫判定 |
| `navigation/` | 实现 `XxxNavigator`：强类型 `push(XxxRoute(...))` 或 `pushRoutePath(router, path)` | 不含业务逻辑 |
| `data/` | 仓库实现、DTO↔领域映射、静态数据 | 不 import 其他模块；不直接操作 `Dio`（经注入的 Retrofit API） |
| `presentation/state/` | Riverpod `Provider` / `FutureProvider.family` / `Controller`，调用仓库接口 | 不直接 `GetIt.I<XxxApi>()` |
| `presentation/pages/` | `ConsumerWidget`/`ConsumerStatefulWidget`，`ref.watch` 状态并渲染 | 不 `new` 仓库实现；不 `import` 他模块页面 |
| `di/` | 仅一个 `@InjectableInit.microPackage()` 空函数，生成微包模块类 | 不手写注册逻辑 |

### 6.2 模块清单表

| 模块 | `moduleId` | 页面/路由 | URL spec | 主要仓库实现（`data/`） | Navigator 实现 | 移动端 | 桌面端 |
|---|---|---|---|---|---|---|---|
| `gxk_module_home` | `home` | 1 | 1 | —（首页聚合其他模块能力，用 `CatalogRepository` 等契约） | `HomeNavigatorImpl` | ✓（Tab 首页） | ✓ |
| `gxk_module_game` | `game` | 4 | 4 | `GameRepositoryImpl`、`CatalogRepositoryImpl` | `GameNavigatorImpl`（强类型 Route） | ✓ | ✓ |
| `gxk_module_discovery` | `discovery` | 6 | 6 | `DiscoveryRepositoryImpl` | `DiscoveryNavigatorImpl` | ✓（Tab 发现） | ✓ |
| `gxk_module_community` | `community` | 4 | 4 | `CommunityRepositoryImpl`、`FeedbackRepositoryImpl` | `CommunityNavigatorImpl` | ✓（Tab 求资源） | ✓ |
| `gxk_module_membership` | `membership` | 9 | 9 | `MembershipRepositoryImpl`、`FavoriteRepositoryImpl`、`PaymentRepositoryImpl` | `MembershipNavigatorImpl`（`pushRoutePath`） | ✓（Tab 会员/我的） | ✓ |
| `gxk_module_auth` | `auth` | 4 | 4 | `AuthRepositoryImpl`、`ProfileRepositoryImpl`、`SecureStorageAuthTokenStore` | `AuthNavigatorImpl` | ✓ | ✓ |
| `gxk_module_system` | `system` | 4 | 4 | `SystemRepositoryImpl` | `SystemNavigatorImpl` | ✓ | ✓ |
| `gxk_module_admin` | `admin` | 18 | 18 | `AdminRepositoryImpl`（`AdminConsoleService` + `AdminRemoteSource` + `AdminMapper`） | `AdminNavigatorImpl` | **✗ 不注册** | ✓ |
| 合计 | — | 50 | 50 | — | — | 7 模块 / 32 页 | 8 模块 / 50 页 |

模块边界的两条硬约束：

1. **页面是模块私有的**：`presentation/pages` 不导出到桶文件（外部无法 `push` 页面类），跨模块只能走 `XxxNavigator` 或 URL 契约。
2. **能力由契约声明**：模块新增跨模块能力时必须同时改 `gxk_contracts`（接口）与模块实现；`gxk_contracts` 的 12 个仓库接口 + 8 个 Navigator 接口构成模块间全部协作面。

### 6.3 模块内协作：页面 ↔ Provider ↔ 仓库 ↔ 模块外

```mermaid
flowchart LR
    subgraph MODA["模块 A（如 home / game 详情页）"]
        PG["Page（ConsumerWidget）"] --> PR["Provider（FutureProvider.autoDispose）"]
        PR --> I1["XxxRepository 接口<br/>（gxk_contracts）"]
        PR --> I2["XxxNavigator 接口<br/>（gxk_contracts）"]
    end
    subgraph MODB["模块 B（如 membership / game）"]
        IMPL1["XxxRepositoryImpl<br/>@Singleton(as: 接口)"]
        IMPL2["XxxNavigatorImpl<br/>@Singleton(as: 接口)"]
    end
    subgraph INF["基础设施"]
        API["gxk_network Retrofit API"]
        DAO["gxk_database DAO"]
        RTR["AppRouter（RootStackRouter）"]
    end
    I1 -. "GetIt 绑定" .-> IMPL1
    I2 -. "GetIt 绑定" .-> IMPL2
    IMPL1 --> API
    IMPL1 --> DAO
    IMPL2 --> RTR
```

跨模块取用方式举例（`game_providers.dart`）：

- 必需依赖：`Provider<GameRepository>((ref) => GetIt.I<GameRepository>())`（由本模块或替身注册）；
- 可选依赖：`GetIt.I.isRegistered<FavoriteRepository>() ? GetIt.I<FavoriteRepository>() : null`（模块 A 不假设模块 B 一定装配，裁剪/单测安全）。

> 这是 P3/P4 在模块内的具体形态：**页面只认接口，实现由容器决定，缺失时优雅降级**。

---

## 7. 依赖注入与组合根

### 7.1 injectable 3 微包（micro-package）原理

Dart/Flutter 中「每个包单独生成 DI 配置」叫 micro-package 模式。本仓库的做法：

```text
每个基础包 / 模块包：
  lib/src/di/module_injection.dart
      @InjectableInit.microPackage()
      void initXxxPackage() {}
  ── build_runner(injectable_generator) ──▶
  lib/src/di/module_injection.module.dart
      class GxkXxxPackageModule extends MicroPackageModule {
        FutureOr<void> init(GetItHelper gh) {
          gh.singleton<GxkModuleX>(() => GxkModuleX());
          gh.singleton<XxxNavigator>(() => XxxNavigatorImpl(gh<RootStackRouter>()));
          gh.singleton<XxxRepository>(() => XxxRepositoryImpl(gh<XxxApi>(), gh<FieldCipher>(), ...));
        }
      }

每个应用（唯一组合根）：
  lib/bootstrap/di.dart
      @InjectableInit(externalPackageModulesBefore: [ExternalModule(GxkCorePackageModule), ..., ExternalModule(GxkModuleXPackageModule)])
      Future<void> configureDependencies() => GetIt.I.init();
  ── build_runner ──▶
  lib/bootstrap/di.config.dart
      extension GetItInjectableX on GetIt {
        Future<GetIt> init(...) async {
          await GxkCorePackageModule().init(gh);
          await GxkDatabasePackageModule().init(gh);
          ...
        }
      }
```

关键点：

- **模块包不互相注册**：`GxkModuleXPackageModule.init` 只注册本包的类和它们对**接口**的绑定；跨包依赖通过 `gh<Interface>()` 从共享容器解析。因此生成代码只 import 自己的包 + `get_it`/`injectable`。
- **应用决定装哪些微包及顺序**：`di.dart` 的 `externalPackageModulesBefore` 是唯一「装了哪些模块」的 DI 侧清单；mobile 的生成文件里不出现 `GxkModuleAdminPackageModule`，desktop 出现。
- **`@module` 抽象类**用于第三方/构造受控对象的提供（`GxkCoreModule`、`GxkNetworkModule`、`GxkDatabaseModule`），其 `@lazySingleton` 方法由生成器搬进对应微包模块。
- **构造注入**：`XxxNavigatorImpl(RootStackRouter router)`、`XxxRepositoryImpl(XxxApi api, FieldCipher cipher, ...)` 由生成器转成 `gh<...>()` 解析，代码里不出现 `GetIt.I`（`bootstrap`/`main` 与少数 Provider/守卫除外）。

### 7.2 GetIt 容器中的对象分类

| 类别 | 例子 | 注册方式 | 生命周期 |
|---|---|---|---|
| 根路由 | `RootStackRouter` → `AppRouter` | `bootstrap()` 手工 `registerSingleton`，**先于** `configureDependencies()` | 进程级，单例 |
| 路由运行时 | `RouteUrlRegistry`、`ExternalRouter`、`DeepLinkLauncher`、`DeepLinkService` | `GxkRouting.install` 手工 `registerSingleton`，在 DI 之后 | 进程级 |
| 加密与配置 | `FieldCryptoSpec`、`FieldCipher`、`GxkApiConfig`、`Dio` | `@lazySingleton`（微包模块生成） | 首次解析时构造 |
| 网络 API / DAO | `GameApi` 等 8 个、`GameCacheDao` 等 5 个 | `@lazySingleton` | 首次解析 |
| 仓库 / 导航器 / 模块描述 | `GameRepositoryImpl`、`GameNavigatorImpl`、`GxkModuleGame` | `@Singleton` / `@Singleton(as: 接口)`，DI 初始化时**急切构造** | 进程级 |
| 令牌存储 | `SecureStorageAuthTokenStore`（`@LazySingleton(as: AuthTokenStore)`） | 延迟构造 | 进程级 |
| 测试替身 | 任意接口实现 | 测试内 `GetIt.I.registerSingleton<Xxx>(fake)` 或 `registerSingleton` 替换后 `bootstrap` | 测试作用域 |

### 7.3 两份清单与「为什么不能合一」

| 清单 | 位置 | 作用 | 生成/手写 |
|---|---|---|---|
| DI 微包清单 | `apps/*/lib/bootstrap/di.dart` → `di.config.dart` | 决定「注册哪些包的对象、按什么顺序初始化」 | 手写注解 + 生成代码 |
| 路由/URL 模块清单 | `apps/*/lib/bootstrap/bootstrap.dart` → `_registeredModules()` | 决定「合并哪些模块的路由表、聚合哪些模块的 URL spec」 | 手写（运行时从 GetIt 取 `GxkModuleX`） |

为什么仍有两份：injectable 3 的微包注册是**编译期**注解合成，运行时无法由 `List<AppModule>` 反推「要执行哪个 `MicroPackageModule.init`」。所以 DI 清单必须保留在 `di.dart`。风险（新增模块漏改一处）由**引导测试兜底**：`bootstrap` 后断言模块 id 列表、合并路径集合、`spec 模式集合 == 路由路径集合`、全部 invoker 可解析；若只加了路由没加 DI 则 `GetIt.I<GxkModuleX>()` 抛错，只加了 DI 没加路由清单则该模块页面不出现在路由表，测试期望的路径集合会失败。

### 7.4 生命周期陷阱与规避

| 陷阱 | 现象 | 本仓库规避 |
|---|---|---|
| 模块 Navigator 构造期要 `RootStackRouter`，但路由器要等模块列表才能建路由表 | 构造循环 / 启动期路由表为空 | `AppRouter(modules: () => _registeredModules())` 只捕获闭包；`routes` 为 `late final`，首次访问在 `runApp` 后；先注册路由器再 `configureDependencies()` |
| `GxkModuleX` 被当成 `@Singleton` 急切构造 | 启动时构造全部仓库/DB/API（可感知冷启动成本） | 已知代价；`@lazySingleton` 的 API/DAO/Dio 本身延迟；演进方向见 §15 |
| 守卫在 `install` 时就要读登录态 | 若构造期解析 `AuthRepository` 可能触发未就绪依赖 | `SessionRouteAuthGuard` 每次访问时惰性 `isRegistered` + `get` |
| 测试间容器污染 | 第二次 `bootstrap()` 失败或状态串扰 | 两端 `bootstrap()` 开头 `if (getIt.isRegistered<RootStackRouter>()) await getIt.reset();`；测试结束按需 reset |
| 桌面构建 `sqlite3` 拉取预编译库 | 网络受限/版本漂移 | 根 `pubspec.yaml` `hooks.user_defines.sqlite3.source: source` + `third_party/sqlite/sqlite3.c` 固定源码编译 |

---

## 8. 启动与装配时序

```mermaid
sequenceDiagram
    autonumber
    participant OS as 平台/用户
    participant Main as main()（apps/*/lib/main.dart）
    participant Boot as bootstrap()（apps/*/lib/bootstrap/bootstrap.dart）
    participant GI as GetIt 容器
    participant DI as configureDependencies()（di.config.dart）
    participant PKG as 各微包模块（PackageModule.init）
    participant TS as AuthTokenStore
    participant L10 as LocaleSettings（slang）
    participant RT as GxkRouting
    participant UI as runApp(GxkXxxApp)
    participant AR as AppRouter
    participant DS as DeepLinkService

    OS->>Main: 进程启动（带或不带深链 URI）
    Main->>Main: WidgetsFlutterBinding.ensureInitialized()
    Main->>Boot: await bootstrap()
    Boot->>GI: isRegistered<RootStackRouter>()? reset()（测试重入）
    Boot->>AR: new AppRouter(modules: _registeredModules)
    Note over AR: 仅保存闭包，路由表 late final 未构建
    Boot->>GI: registerSingleton<RootStackRouter>(router)
    Boot->>DI: await configureDependencies()
    DI->>PKG: core → database → network → 7/8 个模块包 依次 init(gh)
    PKG->>GI: singleton（GxkModuleX、XxxNavigatorImpl、XxxRepositoryImpl）<br/>lazySingleton（Dio、Api、Dao、FieldCipher、TokenStore…）
    Note over GI: NavigatorImpl 构造时解析 appRouter（尚未求值 routes）
    Boot->>TS: await restore()（从安全存储恢复令牌到内存）
    Boot->>L10: useDeviceLocale() 失败回退 zhCn
    Boot->>RT: install(getIt, modules: _registeredModules())
    RT->>RT: 聚合 routeSpecs → RouteUrlRegistry → ExternalRouter<br/>→ ExternalDeepLinkLauncher → registerSingleton × 4
    Boot-->>Main: 返回 AppRouter
    Main->>UI: runApp(ProviderScope(child: GxkMobileApp/GxkDesktopApp(router)))
    UI->>AR: 首次读取 routes → _buildLayout()/_routes（此时全部模块已注册）
    Note over AR: mobile：抽出 5 个 Tab 根作 Shell 子路由 + 27 条平铺<br/>desktop：抽出 7 个 Tab 根作 Shell 子路由 + 43 条平铺
    UI->>UI: MaterialApp.router.config(deepLinkBuilder → DeepLink.defaultPath)
    Main->>DS: addPostFrameCallback → start()
    DS->>DS: 订阅 uriLinkStream + getInitialLink（失败回退 getLatestLink）
    DS->>RT: 对冷启动/后续 URI 走 launch(fromExternal: true)
```

阶段与「不可交换顺序」的原因：

| # | 阶段 | 关键产物 | 顺序约束 |
|---|---|---|---|
| 1 | `ensureInitialized` | Binding | 平台通道（安全存储、路径）可用 |
| 2 | 构造 `AppRouter` 并注册 | `RootStackRouter` 单例 | 必须早于 DI：NavigatorImpl 构造注入需要它 |
| 3 | DI 初始化 | 模块/仓库/API/DAO/TokenStore | 必须在路由表首次求值前完成：`_registeredModules()` 读 GetIt |
| 4 | `AuthTokenStore.restore()` | 内存令牌 | 必须早于首帧与首个请求/深链守卫（`SessionRouteAuthGuard.isLoggedIn` 读 `AuthRepository.currentSession`，会话建立依赖令牌恢复链路） |
| 5 | 本地化 | `LocaleSettings` | 早于 `runApp`，首帧即有正确文案 |
| 6 | `GxkRouting.install` | 注册表 + 路由器 + 深链服务 | 必须在 DI 后（取模块单例）、在 `DeepLinkService.start` 前（取服务） |
| 7 | `runApp` + 首帧布局 | 路由表求值、Shell 挂载 | 路由表求值依赖第 3 步完成 |
| 8 | `postFrame → DeepLinkService.start()` | 冷启动链接分发 | 必须等 Navigator 已挂载，否则跳转无宿主 |

---

## 9. 路由子系统架构摘要

> 完整内容（7 个契约文件、`ExternalRouter` 全分支、`DeepLinkService` 细节、8 模块 50 条映射表、移动端 Tab 拦截、冷启动/未登录/主动调用/按路径导航/Tab 切换 5 组时序、扩展 checklist）见 [`07-routing-architecture.md`](07-routing-architecture.md)。此处保留架构级要点与核心图。

### 9.1 三条通路汇聚到一个根路由

```mermaid
flowchart TB
    subgraph ENTRY["三类入口"]
        E1["① 模块 NavigatorImpl<br/>router.push(GameDetailRoute(...))"]
        E2["② pushRoutePath(router, '/me/favorites')<br/>精确匹配 · 未注册 no-op"]
        E3["③ 外部 URL / 全局调用<br/>DeepLinkService 或 DeepLinkLauncher"]
    end
    E3 --> N["RouteLinkNormalizer<br/>/path · gxk:// · https://gxkgame.com"]
    N --> REG["RouteUrlRegistry<br/>排序后的 50 条 RouteUrlSpec"]
    REG --> ER["ExternalRouter<br/>归一化 → 解析 → 守卫 → invoker"]
    META["RouteMetadata<br/>requiresAuth · requiresAdmin · externalDeepLink"] --> ER
    ER -->|"invoker 调目标模块 Navigator"| E1
    ER -->|"invoker 调目标模块 Navigator"| E2
    E1 --> R["AppRouter（RootStackRouter 单例）<br/>desktop：Shell + 7 Tab 子路由 + 43 平铺<br/>mobile：Shell + 5 Tab 子路由 + 27 平铺"]
    E2 --> R
    R --> SHELL["Shell（两端均为 AutoTabsRouter；desktop NavigationRail / mobile NavigationBar）"]
    R --> PAGE["页面（模块 presentation/pages）"]
```

### 9.2 关键决策与数据

| 决策 | 内容 | 原因 |
|---|---|---|
| 路由契约放契约包 | `RouteUrlSpec`/`RouteMetadata`/`RouteUrlRegistry`/`RouteLinkNormalizer` 在 `gxk_contracts/lib/src/routing/`（纯 Dart） | 模块与运行时都只依赖契约，不互依赖 |
| 每模块 micro router 合并 | `XxxModuleRouter.routes` → `AppModule.routes` → `AppRouter.routes` | 页面归属模块、生成类在模块内，应用不写页面 |
| 每模块 URL 贡献 | `RouteContributor.routeSpecs`，50 条 = 50 页 | 深链与路由表同源，引导测试强制相等 |
| 精确匹配 helper | `resolveRouteByPath` 用 `router.matcher.match(path)`，`pushRoutePath` 统一入口 | `buildPageRoute` 默认前缀匹配且取首匹配，`/` 吞掉一切路径（见 `07` §4.8 实机事故） |
| 声明式守卫 | `requiresAuth` / `requiresAdmin` / `externalDeepLink` 只在 `ExternalRouter` 对外部入口执行 | 站外 URL 是不可信输入；应用内跳转是受信代码 |
| 移动端嵌套 Tabs | Shell 路由 `/`（`GxkMobileShellRoute`）children = 5 个 Tab 根（相对路径 `''`、`discover/rank`、`community`、`membership/checkin`、`me`），其余 27 条顶层 | 切 Tab 用 `TabsRouter.setActiveIndex` 不 push；二级页在 root 栈 push 天然全屏盖住底栏，pop 保留原 Tab |
| Tab 根拦截 | `AppRouter.push` / `pushPath` 覆写：目标为 Tab 根（含 `Shell(单 initialChild)` 形态）→ `popUntilRoot` + `setActiveIndex` | 防深链/模块跳转叠出第二个 Shell |
| 忽略 auto_route 默认深链 | `router.config(deepLinkBuilder: ... return DeepLink.defaultPath)` | 未就绪时白屏、绕过守卫、重复分发 |
| 单进程去重 | `DeepLinkService` 用 `Set<String>` 记录已处理 raw URL | 防冷启动 initial + stream 重复投递与多通道重复 |

核心数据：8 模块 spec 数 = home 1 / game 4 / discovery 6 / community 4 / membership 9 / auth 4 / system 4 / admin 18 = **50**；mobile 32 / desktop 50。两端均用 auto_route 嵌套 Tab：mobile 5 Tab 根 + 27 平铺，desktop 7 Tab 根（含 admin）+ 43 平铺；切换 Tab 调用 `TabsRouter.setActiveIndex`，二级页 push 到 root 栈覆盖外壳。路由相关测试：契约 15、运行时 13、两端引导各 3、mobile shell 5、desktop shell 9。

---

## 10. 横切关注点

### 10.1 错误模型与传播

```mermaid
flowchart LR
    subgraph SRC["错误来源"]
        S1["Dio 超时 / 连接失败 / HTTP 状态"]
        S2["JSON 解析 / DTO 构造失败"]
        S3["业务码 code != 0"]
        S4["安全存储 / Keychain 不可用"]
        S5["路由：未知 URL / 缺参 / 禁外链 / 无权限 / invoker 异常"]
    end
    subgraph NORM["归一化"]
        N1["GxkErrorInterceptor → AppFailure"]
        N2["guardGxkApi → AppFailure.parse / network / 透传"]
        N3["Repository → AppFailure.business"]
        N4["SecureStorageAuthTokenStore：捕获后降级为无令牌"]
        N5["ExternalRouter → RouteOpened / RouteLoginRequired / RouteOpenFailed(reason)"]
    end
    subgraph CONSUME["消费"]
        C1["Provider AsyncValue.error(AppFailure) → 错误视图"]
        C2["路由调用方按 sealed 结果分支 / onFailure 日志"]
    end
    S1 --> N1 --> N2
    S2 --> N2
    S3 --> N3
    S4 --> N4
    S5 --> N5
    N2 --> C1
    N3 --> C1
    N4 --> C1
    N5 --> C2
```

- `AppFailure` 类别面向 UI：`timeout`、`network`、`unauthorized`、`business`、`parse`；页面据类别渲染重试/提示/登录引导。
- 路由结果面向调用方：sealed `RouteOpenResult` 强制 `switch` 穷尽；失败原因 `RouteFailureReason` 7 值：`noMatch`、`missingParam`、`paramTypeMismatch`、`targetUnavailable`、`unauthorized`（保留）、`forbidden`、`externalDisabled`。
- 原则：**底层不抛 UI 文案型异常，上层不解析字符串错误**；`AppFailure` 自带 `message` 默认文案用于兜底展示。

### 10.2 状态管理与依赖注入的边界（Riverpod 3）

| 机制 | 用途 | 约定 |
|---|---|---|
| `Provider<T>` | 从 GetIt 取接口（`gameRepositoryProvider`） | 便于测试 `overrideWithValue` 或 GetIt 替身 |
| `FutureProvider.autoDispose(.family)` | 异步数据：`gameListProvider(query)`、`gameDetailProvider(articleId)`、`gameSearchProvider` | 页面离开自动释放；`family` 以不可变查询对象为 key |
| `ConsumerWidget` / `ConsumerStatefulWidget` | 页面订阅 `ref.watch` | 不把 `AsyncValue` 再包一层可变状态 |
| Controller（`auth_controller.dart`） | 表单/提交动作与会话交互 | 调 `AuthRepository` 契约 |
| `ProviderScope` | 应用根注入容器 | `main()` 包裹应用组件 |

边界：**GetIt 管对象生命周期与接口绑定，Riverpod 管页面/请求级状态与重建**。两者只在 Provider 函数体内交汇（`GetIt.I<T>()`），不允许在 Widget 里直接 `GetIt.I` 取仓库（少数外壳/守卫例外）。

### 10.3 认证会话、令牌与安全存储

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant LP as LoginPage
    participant AC as AuthController
    participant AR as AuthRepositoryImpl
    participant CIP as FieldCipher
    participant API as AuthApi
    participant TS as SecureStorageAuthTokenStore
    participant KV as SecureKeyValueStore（flutter_secure_storage）
    participant AI as AuthInterceptor（网络层）

    U->>LP: 输入邮箱/密码，点登录
    LP->>AC: 提交
    AC->>AR: login(email, password)
    AR->>CIP: encrypt(password)（与服务端响应字段同一 AES-256-CBC）
    AR->>API: POST /auth/login（密文口令）
    API-->>AR: LoginEnvelopeDto
    AR->>AR: _completeAuth → 构造 AuthSession、广播 watchSession()
    AR->>TS: saveToken(token)
    TS->>TS: 内存 _token 立即生效
    TS--)KV: 异步 write('gxk_access_token', token)（失败静默）
    AR-->>AC: AuthSession
    AC-->>LP: 成功（登录/注册/找回等）
    Note over AI: 之后任意请求：AuthInterceptor.onRequest 读 TS.accessToken 同步附加 Bearer
    Note over TS: 冷启动：bootstrap 调 restore() 从 KV 读回；Keychain 不可用（如单测）降级为内存空令牌
```

- 令牌**双写**：内存镜像（拦截器同步读取）+ 系统安全存储（异步持久化、失败不阻塞主流程）。
- 密码与响应字段使用同一 `FieldCipher`：这是 API 逆向结论（`docs/01`、`docs/data/crypto-spec.json`），`AuthRepositoryImpl` 在提交前调用 `_cipher.encrypt(password)`。
- 会话变更流：`AuthRepositoryImpl` 用 `StreamController<AuthSession?>.broadcast()` 暴露 `watchSession()`（先 `yield` 当前值再 `yield*` 增量）；`currentSession` 供守卫同步读。
- 登出：`logout()` 清会话 + `clearToken()`（内存置空 + 异步删除持久项）。

### 10.4 缓存一致性与降级策略（remote-first + cache fallback）

```mermaid
flowchart TD
    A["Repository.fetchGames(query)"] --> B["guardGxkApi → API"]
    B --> C{"调用成功?"}
    C -- 是 --> D{"code == 0 且有 data?"}
    D -- 否 --> E["throw AppFailure.business(code, message)"]
    D -- 是 --> F["DTO → 领域模型"]
    F --> G["DAO.upsertSummaries(records, now)"]
    G --> H["返回 GameListResult(fromCache: false)"]
    C -- "否（AppFailure）" --> I{"允许回退?<br/>无关键词 且 page == 1"}
    I -- 否 --> J["rethrow（搜索/翻页失败直接暴露）"]
    I -- 是 --> K["DAO.recentGames(limit: pageSize)"]
    K --> L{"缓存为空?"}
    L -- 是 --> J
    L -- 否 --> M["缓存记录 → 领域模型<br/>返回 fromCache: true"]
```

原理：把「网络优先、缓存兜底」作为**仓库层策略**而不是页面判断——页面只拿到 `GameListResult`（含 `fromCache` 标志）。缓存键与查询维度不匹配时（搜索关键词、翻页）必须 `rethrow`，避免错误数据误导用户。其他缓存（收藏、签到记录、订单、专题、搜索历史）同理：写入时落 drift，离线可读。

### 10.5 本地化流程

```mermaid
flowchart LR
    A["lib/i18n/zh-CN.i18n.json · en.i18n.json"] -->|"build_runner：slang_build_runner"| B["strings.g.dart · strings_zh_CN.g.dart · strings_en.g.dart<br/>Strings / Translations / AppLocale / context.t"]
    B --> C["main/bootstrap：LocaleSettings.useDeviceLocale()<br/>异常回退 AppLocale.zhCn"]
    C --> D["应用根 TranslationProvider 包裹 MaterialApp"]
    D --> E["页面 context.t.xxx（随 Locale 变更重建）"]
```

`build.yaml` 固定：`base_locale: zh-CN`、`fallback_strategy: base_locale`、`input_file_pattern: .i18n.json`、`output_file_name: strings.g.dart`、`lazy: false`（全量内嵌，无运行时异步加载）、`flutter_integration: true`、`key_case: camel`、插值 `{{var}}`（double_braces）。模块内另有纯 Dart 标签映射（`presentation/l10n/*_labels.dart`）用于非 UI 文案，不经过 slang。

---

## 11. 构建、代码生成与工具链

### 11.1 生成器矩阵

| 生成器 | 作用范围 | 产物模式 | 触发点 |
|---|---|---|---|
| `injectable_generator` | 所有基础包/模块包/应用 | `*.module.dart`（微包模块）、`di.config.dart`（应用 `GetItInjectableX.init`） | `@InjectableInit.microPackage()`、`@InjectableInit`、`@module`、`@Singleton/@LazySingleton/@Injectable` |
| `freezed` + `json_serializable` | `gxk_contracts`（模型）、`gxk_network`（DTO）、部分模块 | `*.freezed.dart`、`*.g.dart` | `@freezed`、`@JsonSerializable` |
| `retrofit_generator` | `gxk_network` | `src/api/*.g.dart` | `@RestApi()` |
| `auto_route_generator` | 8 个模块 | `router/*.gr.dart`（`XxxRoute`、`XxxRoute.page`） | `@AutoRouterConfig` + `@RoutePage()` |
| `drift_dev` | `gxk_database` | `gxk_database.g.dart`、`daos/*.g.dart` | `@DriftDatabase`、`@DriftAccessor`、表类 |
| `slang_build_runner` | `gxk_l10n` | `i18n/strings*.g.dart` | `build.yaml` targets |
| `flutter_gen_runner` | `gxk_ui`、应用 | `lib/gen/assets.gen.dart` 等 | `flutter: assets:` 声明 |
| `build_runner` | 上述全部（开发依赖） | 统一驱动 | `dart run build_runner build --delete-conflicting-outputs` |

### 11.2 生成物流水线

```mermaid
flowchart LR
    SRC["源码 + 注解<br/>@freezed · @RestApi · @AutoRouterConfig<br/>@InjectableInit · @DriftDatabase · .i18n.json · assets"] --> BR["每包 dart run build_runner build<br/>（仓库根无 build_runner；16/17 个包各自执行）"]
    BR --> GEN["生成物：*.g.dart · *.freezed.dart · *.gr.dart<br/>*.module.dart · *.config.dart · strings*.g.dart · assets.gen.dart"]
    GEN --> GIT["git 忽略：不入库"]
    GEN --> ANA["flutter analyze（排除生成物）"]
    GEN --> TEST["flutter test（15 个测试目标）"]
    subgraph HOOK["原生构建钩子"]
        H1["hooks.user_defines.sqlite3.source: source<br/>+ third_party/sqlite/sqlite3.c"] --> H2["native_assets 随应用编译 SQLite"]
    end
    BR --> HOOK
```

### 11.3 依赖与覆盖（`pubspec.yaml` 顶层）

| 项 | 值 | 原因 |
|---|---|---|
| `workspace` | 17 个成员 | 单一 lock/解析；路径依赖统一 `resolution: workspace` |
| `dependency_overrides.html` | `0.15.6` | `flutter_html 3.0.0` 使用了 `html 0.15.8` 移除的内部 `query_selector.matches`，锁回最后兼容版 |
| `hooks.user_defines.sqlite3.source` | `source` + `third_party/sqlite/sqlite3.c` | 不再依赖下载预编译 sqlite3 二进制，随应用编译固定版本 SQLite，构建可复现、离线可用 |
| `dev_dependencies.flutter_lints` | `^6.0.0` | 全仓 lint 基线 |
| `analysis_options.yaml` | 排除生成物与 `gen/`、`build/`；忽略 `invalid_annotation_target`（freezed 常见）、`deprecated_member_use`（Flutter 3.50 将 `flutter/material.dart` 迁往 `material_ui`，保留标准 import 避免提前引入依赖）；`avoid_print: true` | 零告警门禁下允许既有生成/迁移噪声 |

### 11.4 生成物策略的工程原因

- **不入库**：避免 16 个包的生成代码产生大量无意义 diff 与合并冲突；`pubspec.lock` 入库保证依赖可复现，生成物由同一版本 `build_runner` 重生成。
- **代价**：克隆/拉取后必须逐包执行 `dart run build_runner build --delete-conflicting-outputs`，否则 `*.gr.dart` / `di.config.dart` 缺失导致编译失败；这是新环境第一步。
- **风险与缓解**：不同机器生成器小版本不一致可能产生「仅空白/排序」差异（不入库故不影响提交）；CI 应固定 `pubspec.lock` 后 `flutter pub get` 再生成。`analysis_options` 排除生成物避免生成代码风格噪音掩盖手写代码告警。

---

## 12. 测试与质量工程

### 12.1 测试目标清单（15 个目标，188 个用例，全绿）

| 目标 | 文件数 | 用例数 | 层次与重点 |
|---|---|---|---|
| `packages/gxk_core` | 1 | 6 | 加密/解密向量、空串填充、`deepDecrypt`、令牌/失败模型 |
| `packages/gxk_contracts` | 1 | 15 | 路由契约（codec / `decodeAll`、`RouteArgs`、注册表特异性/失败分支/往返、`buildUrl`、spec 校验、normalizer 白名单） |
| `packages/gxk_network` | 1 | 4 | 拦截器与 `guardGxkApi` 错误映射 |
| `packages/gxk_routing` | 2 | 13 | `ExternalRouter` 9 分支（含 `CallbackRouteAuthGuard`）、`DeepLinkService` 4 分支 |
| `packages/gxk_database` | 1 | 2 | drift 表/DAO 基本读写 |
| `packages/modules/gxk_module_home` | 2 | 6 | 首页 Provider/导航 |
| `packages/modules/gxk_module_game` | 4 | 13 | 仓库映射与缓存回退、详情 HTML 解析、导航器 |
| `packages/modules/gxk_module_discovery` | 3 | 14 | 发现数据/标签/导航 |
| `packages/modules/gxk_module_community` | 5 | 14 | 社区/反馈/导航 |
| `packages/modules/gxk_module_membership` | 7 | 25 | 收藏/订单/支付/签到、Provider、导航 |
| `packages/modules/gxk_module_auth` | 4 | 20 | 仓库/令牌存储/登录注册页交互（含登录页注册与忘记密码入口） |
| `packages/modules/gxk_module_system` | 4 | 15 | 系统页/链接/导航 |
| `packages/modules/gxk_module_admin` | 3 | 21 | 后台控制台服务/映射/页面/导航（桌面能力） |
| `apps/desktop` | 2 | 12 | 引导装配一致性 + 3 反查；DesktopShell 9 用例（Tab 切换不 push、二级页遮挡、返回保留 Tab、Tab 根拦截） |
| `apps/mobile` | 2 | 8 | 引导装配一致性 + 3 反查；MobileShell 5 用例 |
| **合计** | **42** | **188** | — |

### 12.2 测试金字塔与替身策略

```mermaid
flowchart TB
    E2E["实机/模拟器验证（人工 + 截图）<br/>macOS 深链 · Android 真机 Tab/登录/深链"] --> WID["Widget 测试（少量）<br/>LoginPage 入口 · MobileShell · DesktopShell · Admin 页面"]
    WID --> INT["装配/集成测试（中量）<br/>bootstrap：DI + 路由表 + URL 注册表 + invoker 解析 · Repository+Dao 缓存回退 · ExternalRouter 全分支"]
    INT --> UNIT["单元测试（大量）<br/>codec/registry/normalizer · FieldCipher · guardGxkApi · mapper · label · Provider"]
```

| 测试难点 | 替身/手法 |
|---|---|
| 应用 `bootstrap()` 会急切构造仓库、打开 drift、读 Keychain、PathProvider | 测试 `setMockMethodCallHandler('plugins.flutter.io/path_provider', → Directory.systemTemp.path)`；`SecureStorageAuthTokenStore.restore` 捕获异常降级；`bootstrap` 开头 `reset()` 保证可重入 |
| 平台深链流 | `FakeAppLinkSource`（`StreamController<Uri>`、可控 `getInitialLink` 抛错/`getLatestLink`） |
| 外部 HTTP | 仓库测试注入假 API 实现（Retrofit 抽象类可 `implements`）；`ExternalRouter` 用内存 `RouteServiceLocator` + 假守卫 + 记录调用次数的 invoker |
| 路由导航 | `MaterialApp.router` 挂真实 `AppRouter` + `ProviderScope`，断言 `router.stack` 长度、`NavigationBar` 存在性、页面名称 |
| 时间相关 | 仓库/缓存写入用注入或 `DateTime.now()` 容忍度断言 |

### 12.3 质量门禁

| 门禁 | 命令/方式 | 通过标准 |
|---|---|---|
| 静态分析 | 根目录 `flutter analyze` | `No issues found`（生成物已排除） |
| 全量测试 | 15 个目标逐个 `flutter test`（根目录不含测试包） | 188 passed |
| 构建冒烟 | `cd apps/desktop && flutter build macos --debug`；`cd apps/mobile && flutter build apk --debug` | 成功产物 |
| 实机冒烟 | macOS `open gxk://games/...`；Android 真机 `adb install -r` 后逐项验收 | 深链进详情、Tab 切换、二级页全屏遮底栏、未登录全屏登录、注册/找回入口可达 |
| 提交卫生 | 每阶段独立 commit；`git status` 干净；推远端 | 提交历史可回溯（当前 40+ 提交） |

### 12.4 装配一致性测试（P9 的落地方式）

两端 `bootstrap_test.dart` 的三个核心用例：

1. **装配清单**：`router.moduleIds == ['home','game','discovery','community','membership','auth','system'(,'admin')]`；关键路径出现；mobile 无 `/admin*`；关键仓库/导航器/API 已注册。
2. **双清单 + invoker 可解析**：`_flattenRoutes(router.routes).keys == registry.specs.map(pattern)`；对每条 spec 断言 `spec.buildInvoker(locator)` 不抛（即其目标 Navigator 能从容器解析）；抽验 3 个真实 URL 的强类型解码（`/games/42?fromSearch=true` → `articleId=42`、百分号编码专题、中文搜索词）。
3. **精确反查**：对展平路由树的每条静态路径 `resolveRouteByPath(router, path)` 必须得到对应页面（Tab 根得到「Shell + 单 child」形态）；不存在路径返回 `null`。

---

## 13. 架构决策记录（ADR）

| ID | 决策 | 背景/驱动 | 备选与否决原因 | 后果 |
|---|---|---|---|---|
| ADR-01 | 单仓 pub workspace，17 成员（7 基础包 + 8 模块 + 2 应用） | 多端共享逻辑、统一版本 | 多仓（版本联动成本高、契约漂移）；单包（无法强制边界） | `pubspec_overrides` 不需要；每包独立 `build_runner` |
| ADR-02 | 引入 `gxk_contracts` 作为唯一跨模块契约包 | 模块间零编译依赖 | 模块互引（耦合、无法裁剪）；在应用层定义接口（模块反向依赖应用） | 改接口需改契约包 + 实现 + 生成；跨模块能力集中可审 |
| ADR-03 | injectable 3 微包 + 应用层 `externalPackageModulesBefore` 组合 | 需要构造注入且各包独立生成 | 手写 Service Locator（样板多、易漏）；仅用 Riverpod 做 DI（无法给 `gxk_routing`/拦截器等非 Widget 层统一供依赖） | 两份清单（DI vs 路由）；新增模块改两处 + 测试兜底 |
| ADR-04 | 每模块自带 `RootStackRouter` 声明、应用合并 `module.routes` | auto_route 官方 Micro/External Packages 模式 | 应用集中写全部路由（应用知道所有页面，违反 P5）；动态注册 API（auto_route 11 不支持运行时增量注册） | 模块路由生成物在模块内；应用只做合并；mobile 额外重构 Tabs |
| ADR-05 | URL 契约 + `ExternalRouter` + `DeepLinkService`（`gxk_routing`） | 深链/通知/WebView 需要统一入口与守卫 | 直接在各处 `pushRoutePath`（守卫/归一化/结果分支散落）；用 auto_route 自带深链（启动早期路由表未就绪、绕过守卫） | 多两个包与契约层；换来确定性可测的外部入口 |
| ADR-06 | 按路径跳转用 `matcher.match` 精确解析，`pushRoutePath` 统一封装 | 实机发现 `buildPageRoute` 前缀匹配使 `/` 吞掉全部路径 | 给 `buildPageRoute` 传 `includePrefixMatches: false` 并取末匹配（行为依赖内部约定、调用点易遗漏）；各自手写 match（重复） | 全部模块 Navigator 与双端 Shell 均统一走 `pushRoutePath`；`AppRouter.push/pushPath` 拦截 Tab 根 |
| ADR-07 | 移动端 Tab 用 `AutoTabsRouter` 嵌套路由（Shell 为父路由，5 个 Tab 根为子路由） | 旧的手写隐藏底栏在 pop 回 Shell 时不恢复；用户明确要求切 Tab 不 push | 手写 `IndexedStack` + `setState`（与路由器状态分裂、无法被深链切 Tab）；每个 Tab 一个独立 Navigator（与 root 栈交互复杂） | 二级页天然全屏；新增 `push/pushPath` 拦截防叠 Shell；Tab 根被重建为子 `AutoRoute`，要求其无可构造函数参数 |
| ADR-08 | 外部入口守卫用 `RouteMetadata` 声明式策略，由 `ExternalRouter` 执行 | 守卫逻辑一处可审、可测；模块只声明策略 | 守卫写在各模块 Navigator（外部入口无法统一拦截）；路由插件（依赖重、难按声明式元数据测试） | 只对外部入口生效；应用内跳转不强制（见 §15） |
| ADR-09 | 错误统一为 `AppFailure`（网络层拦截器 + `guardGxkApi` + 仓库业务码） | UI 简化、错误可归类 | 各层自定义异常（UI 分支爆炸）；直接抛 `DioException`（泄漏传输细节） | 仓库需学习映射约定；`toString` 文案不参与逻辑 |
| ADR-10 | 网络层字段级解密前置到拦截器（响应 `deepDecrypt`），口令加密后发送 | 服务端密文字段与 DTO 解耦；与 Web 端同 cipher | DTO 层逐字段解密（重复、易漏、与接口字段耦合）；页面解密（更晚） | 解密失败原样保留可兼容明文路由；密文判断基于「能否解出合法 UTF-8」启发式（见 `01`） |
| ADR-11 | 本地缓存用 drift SQLite，落 `getApplicationSupportDirectory`，remote-first + cache fallback 放仓库层 | 离线可读、桌面不弹授权框 | `shared_preferences`（结构化缓存弱）；`getApplicationDocumentsDirectory`（macOS 授权框、隐私暴露） | 缓存键与查询维度需匹配，不匹配必须 rethrow |
| ADR-12 | 生成物不入库、源码注解为唯一真实来源；SQLite 以源码随包编译 | 减少 diff 冲突；构建可复现/离线 | 生成物入库（噪声、冲突）；默认下载预编译库（网络/版本风险） | 新环境必须逐包 build_runner；`build_runner` 版本随 lock 固定 |

---

## 14. 质量属性与权衡

| 质量属性 | 设计支撑 | 现状评价 | 代价/权衡 |
|---|---|---|---|
| **可修改性** | 契约包分层、UI/状态/数据分离、特性模块自治 | 高：新增页面只动 1 个模块（+ 路径常量），新增模块加 1 包 + 2 处清单 | 改跨模块接口要动契约包，全量重生成 |
| **可测试性** | 4 处 DIP、构造注入、`AppLinkSource`/`RouteAuthGuard` 可替身、纯函数注册表 | 高：188 用例不依赖真实网络；`gxk_core`/`gxk_network`/契约可纯 Dart 测 | `bootstrap` 测试需 mock PathProvider、重入要 `reset()` |
| **可裁剪/可移植性** | 平台差异只在应用层；mobile 不依赖 admin；五平台深链 | 中高：admin 裁剪三处一致（依赖/DI/路由） | Tab 根在移动端有「无可构造参数」的隐含前提 |
| **可观测/可诊断** | 路由失败 `onFailure` 统一 `debugPrint`、`RouteOpenResult` 带 `reason/detail`、`AppFailure` 带类型 | 中：暂无结构化日志/埋点接入点 | 失败原因需调用方自行上报 |
| **性能** | `@lazySingleton` 延迟构造 API/DAO/Dio；页面状态 `autoDispose`；drift 单实例 | 中：`GxkModuleX` 与仓库急切单例在启动期构造全部依赖 | 冷启动成本随模块增长；见 §15-5 |
| **安全性** | 密码密文传输、Keychain/Keystore 令牌、后台禁外链 + 双角色校验、响应字段逐层解密、DB 移出文稿目录 | 中高：客户端无长期密钥保护（固定 key 为客户端固有风险，见 `01` 安全评价） | 固定 key 可被提取；需服务端侧风控与 HTTPS 保障 |
| **可演进性** | 接口稳定、结果 sealed、失败枚举可扩展 | 中高：`returnTo`、`RouteInvoker` 泛型、深链去重窗口留有演进位 | 泛型化会波及全部 spec invoker 闭包 |
| **一致性/可预期性** | 精确匹配、排序确定性、去重、单入口装配 | 高：同一 URL 解析结果确定；同一列表从缓存/网络返回同一领域模型 | `DeepLinkService` 去重无时间窗（同链接不二次处理） |

---

## 15. 已知风险与演进路线

| # | 风险/缺口 | 影响 | 建议与触发条件 |
|---|---|---|---|
| 1 | `RouteLoginRequired.returnTo` 只记录不消费 | 未登录用户深链登录成功后停留登录页，不回原目标 | 在登录成功回调/会话监听处读 `returnTo` 并 `launch(returnTo)`；需先确认「登录成功」的统一出口（AuthRepository `_completeAuth` 流） |
| 2 | `RouteInvoker` 固定 `Future<void>` | 无法取 pop 返回值 | 出现「页面需返回结果」的业务再做泛型 `Future<T?>`；需全量调整 50 条 invoker 闭包与 Navigator 接口 |
| 3 | `DeepLinkService` 去重无时间窗 | 重复点同一链接不再响应 | 改带窗口去重或按「当前栈是否已在目标」判断；改动局限于 `_handled` |
| 4 | 桌面 7 个 Tab 根与 `/games/hot`、`/games/:articleId` 等二级路径共存 | 依赖 auto_route 精确匹配完整消耗路径段，不会把二级路径吞进 `/games` Tab | 双端引导测试逐路径精确反查兜底；新增与 Tab 根同前缀的二级路由时须补反查用例 |
| 5 | `GxkModuleX`/仓库/导航器 `@Singleton` 急切注册 | 启动期构造全部对象（Repository、HTTP 客户端、DAO、TokenStore） | 压测冷启动后评估 `@LazySingleton`；需同步调整 `_registeredModules()`（从 GetIt 取模块）与路由表构建时机（首次访问仍晚于 DI） |
| 6 | DI 微包清单与路由模块清单两份手写 | 新增模块漏改一处；但 `_registeredModules()` 从 GetIt 取模块、且 `buildInvoker` 在构建期即解析 Navigator，双端引导测试能兜住漏注册 | 生成期模块清单或校验脚本；短期在 PR 模板加入「新增模块 checklist」 |
| 7 | Tab 根以 `source.page` 重建 `AutoRoute` | 若 Tab 根将来需要构造参数会丢失 | 改为保留源 `AutoRoute` 只改 path/initial（待确认 auto_route 11 API 能力） |
| 8 | 外部入口 `requiresAuth` 只对 URL 生效 | 应用内代码可未登录 push 需登录页 | 页面级重定向或给 `pushRoutePath` 增加守卫开关；按业务安全等级评估 |
| 9 | 发布侧文件不在仓库：Windows 注册表、Linux `.desktop`、HTTPS App Links 的 AASA/assetlinks | 安装后 `gxk://` 才可用；`https://` 链接无法唤起 | 打包脚本/安装器统一补齐；服务端配置文件随部署流水线 |
| 10 | 生成物不入库 + 16 个包分别生成 | 新环境/CI 首次耗时；易忘生成 | 在 CI 固定 `build_runner` 版本（lock 已约束）并缓存 `.dart_tool`；文档固定首步命令 |

---

## 16. 附录

### 16.1 目录速查

```text
gxkgame_app/
├── pubspec.yaml                  # workspace 根：17 成员、html override、sqlite3 source hook
├── analysis_options.yaml         # 排除生成物、lint 规则
├── third_party/sqlite/sqlite3.c  # 随包编译的 SQLite 源码
├── docs/                         # 01–07 文档 + data/ 机器可读规范 + README 索引
├── packages/
│   ├── gxk_core/                 # 纯 Dart 内核（加解密、令牌抽象、失败模型、分页、DI 模块）
│   ├── gxk_contracts/            # 模型、仓库接口、导航契约、路由契约（routing/）、AppModule
│   ├── gxk_routing/              # ExternalRouter、DeepLinkService、守卫、install
│   ├── gxk_network/              # Dio 拦截器链、Retrofit API、DTO（纯 Dart）
│   ├── gxk_database/             # drift 库、7 表、5 DAO
│   ├── gxk_ui/                   # 主题、通用组件、flutter_gen 资源
│   ├── gxk_l10n/                 # slang 词条与生成 Strings
│   └── modules/
│       ├── gxk_module_home/      # 首页（/，Tab 根）
│       ├── gxk_module_game/      # 列表、详情、热榜、搜索
│       ├── gxk_module_discovery/ # 发现、排行、推荐、专题、专题文章、音乐
│       ├── gxk_module_community/ # 社区、笔记、FAQ、关于
│       ├── gxk_module_membership/# 我的、收藏、下载、订单、签到、抽奖、激活、支持
│       ├── gxk_module_auth/      # 登录、注册、忘记密码、资料、安全令牌存储
│       ├── gxk_module_system/    # 关于、支持、游戏盒、设置
│       └── gxk_module_admin/     # 管理后台（18 页，仅桌面）
└── apps/
    ├── desktop/                  # 桌面应用：NavigationRail 外壳、8 模块、macOS/Windows/Linux 工程
    └── mobile/                   # 移动应用：AutoTabsRouter 外壳、7 模块、Android/iOS 工程
```

### 16.2 常用命令

```bash
# 依赖（根目录一次）
flutter pub get

# 生成（每包，仓库根无 build_runner）
(cd packages/gxk_core && dart run build_runner build --delete-conflicting-outputs)
(cd packages/gxk_contracts && dart run build_runner build --delete-conflicting-outputs)
(cd packages/gxk_network && dart run build_runner build --delete-conflicting-outputs)
(cd packages/gxk_database && dart run build_runner build --delete-conflicting-outputs)
(cd packages/gxk_l10n && dart run build_runner build --delete-conflicting-outputs)
(cd packages/gxk_ui && dart run build_runner build --delete-conflicting-outputs)
for m in packages/modules/gxk_module_*; do (cd "$m" && dart run build_runner build --delete-conflicting-outputs); done
(cd apps/desktop && dart run build_runner build --delete-conflicting-outputs)
(cd apps/mobile && dart run build_runner build --delete-conflicting-outputs)

# 静态分析 / 测试
flutter analyze
(cd packages/gxk_core && flutter test) && (cd packages/gxk_contracts && flutter test) # …逐目标

# 构建
(cd apps/desktop && flutter run -d macos)
(cd apps/mobile && flutter build apk --debug)

# 深链实机验证（macOS）
open "gxk://games/93ouaatos4c0?fromSearch=true"
```

### 16.3 术语表

| 术语 | 含义 |
|---|---|
| workspace 成员 | 根 `pubspec.yaml` 列出的 17 个包/应用之一 |
| 微包模块（MicroPackageModule） | injectable 3 为每个包生成的 DI 注册类 `GxkXxxPackageModule` |
| 组合根（Composition Root） | 唯一装配对象图的位置：`apps/*/lib/bootstrap/` |
| 契约（Contract） | `gxk_contracts` 中的模型、接口、值对象；模块与运行时共同依赖的最小共识 |
| 路由契约（`RouteUrlSpec`） | 一条 URL 模式 + 参数 + invoker 构造器 + 守卫元数据的不可变声明 |
| invoker | `Future<void> Function(RouteArgs)`，由 `buildInvoker(locator)` 惰性生成，调用目标模块 Navigator |
| 双清单校验 | 引导测试断言「URL spec 模式集合 == 合并路由树展平路径集合」 |
| 通路 ①/②/③ | 强类型 Route push / `pushRoutePath` 精确路径 / 外部 URL 经 `ExternalRouter` |
| field cipher | 服务端对 JSON 中部分字符串字段做 AES-256-CBC 加密的机制（客户端同 cipher 加密口令） |
| remote-first + cache fallback | 先请求远端，失败时按条件降级读本地 drift 缓存并标记 `fromCache` |
| AppFailure | 全应用统一错误类型（`timeout/network/unauthorized/business/parse`） |
| `RouteOpenResult` | 外部路由 sealed 结果：`RouteOpened / RouteLoginRequired / RouteOpenFailed` |

### 16.4 关键文件索引（跨包）

| 主题 | 入口文件 |
|---|---|
| 加密 | `packages/gxk_core/lib/src/crypto/field_cipher.dart`、`field_crypto_spec.dart` |
| 错误/令牌 | `packages/gxk_core/lib/src/result/app_failure.dart`、`auth/auth_token_store.dart` |
| 网络装配 | `packages/gxk_network/lib/src/di/network_module.dart`、`client/*_interceptor.dart`、`client/api_guard.dart` |
| 本地库 | `packages/gxk_database/lib/src/di/database_module.dart`、`src/gxk_database.dart`、`src/daos/*.dart` |
| 路由契约 | `packages/gxk_contracts/lib/src/routing/*.dart`、`navigation/*.dart`、`module/app_module.dart` |
| 路由运行时 | `packages/gxk_routing/lib/src/*.dart` |
| 应用装配 | `apps/desktop/lib/bootstrap/*`、`apps/mobile/lib/bootstrap/*`、`apps/*/lib/app/*` |
| 路由细节 | `docs/07-routing-architecture.md` |
| API/加密规范 | `docs/01-api-analysis.md`、`docs/data/crypto-spec.json`、`docs/data/api-endpoints.json` |
