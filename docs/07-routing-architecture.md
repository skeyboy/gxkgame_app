# 07 · 路由子系统架构与原理（模块组织、依赖结构、契约与运行时）

> 范围：`packages/gxk_contracts`（路由契约）、`packages/gxk_routing`（运行时）、`packages/modules/*`（8 个业务模块的路由表、Navigator、URL 贡献）、`apps/desktop` 与 `apps/mobile`（根路由、Shell、引导装配）。
> 定位：`02-architecture.md` §6 给出的是最小可用路由骨架，`05-routing-optimization.md` 记录的是优化项与实机验证，本文是**路由专题的架构原理文档**；项目整体的分层、依赖规则、DI、网络/存储/状态/测试等全局架构见 [`06-architecture-principles.md`](06-architecture-principles.md)，本文相当于其第 9 章「路由子系统」的完整展开。
> 基线：当前 `main`，15 个测试目标 188 个用例全绿。

---

## 0. 阅读地图

| 想了解 | 直接看 |
|---|---|
| 全局长什么样 | §1 全景原理图、§1.2 四层架构图 |
| 谁依赖谁、为什么不会循环依赖 | §3 分层与依赖结构 |
| URL 怎么匹配、参数怎么变成强类型 | §4 契约层 |
| 深链进来后怎么鉴权、怎么跳 | §5 运行时层、§8 时序图 |
| 8 个模块各自贡献了什么 | §6 模块层（50 条映射总表） |
| 应用启动做了什么、移动端 Tab 为什么全屏遮挡 | §7 应用装配层 |
| 加一个页面要改哪些地方 | §11 扩展指南 |
| 还有什么没做 | §12 已知边界与演进路线 |

---

## 1. 全景：路由体系一图看懂

### 1.1 原理总图（ASCII）

```text
                         ┌──────────────────────────────────────────────┐
   应用内代码             │  Page / Provider / Shell                     │
   (模块内部、应用外壳)   └───────┬───────────────┬──────────────┬───────┘
                                 │               │              │
                 ① 强类型 Route  │   ② 跨模块契约 │  ③ 全局 URL  │
                 push(XxxRoute)  │ Navigator 接口 │  launch(url) │
                                 ▼               ▼              │
                    ┌──────────────────────────────────┐        │
                    │      RootStackRouter（AppRouter）│        │
                    │  ┌────────────────────────────┐  │        │
                    │  │ 合并后的路由表（50 / 32）   │  │        │
                    │  └────────────────────────────┘  │        │
                    └──────────────────────────────────┘        │
                                 ▲                              ▼
                                 │ pushRoutePath                  ┌────────────────────────────┐
                                 │ (精确匹配)                     │ gxk_routing 运行时          │
                                 │                                │ DeepLinkService             │
                    ┌────────────┴───────────┐                    │   ↓ AppLinkSource(app_links)│
                    │ gxk_contracts 导航部分  │                    │ ExternalRouter              │
                    │ AppRoutePaths           │◀── 共享路径常量 ───│   ↓ 归一化 → 注册表 → 守卫  │
                    │ resolveRouteByPath      │                    │   ↓ invoker(locator)(args)  │
                    │ pushRoutePath           │                    └─────────────┬──────────────┘
                    └─────────────────────────┘                                  │
                                 ▲                                               ▼
                    ┌────────────┴────────────────────────────────────────────────────┐
                    │ gxk_contracts 路由契约（纯 Dart 值对象）                       │
                    │ RouteUrlSpec / RouteMetadata / RouteUrlRegistry / Normalizer    │
                    └───────────────────────────────▲─────────────────────────────────┘
                                                    │ 每个模块贡献 routeSpecs（共 50 条）
                    ┌───────────────────────────────┴─────────────────────────────────┐
                    │ 8 个业务模块：XxxModuleRouter + XxxNavigator + XxxRouteContributor│
                    └──────────────────────────────────────────────────────────────────┘
```

三条导航通路，**最终汇聚到同一个 `RootStackRouter` 和同一份路由表**：

| # | 通路 | 入口 | 输入 | 是否经 URL 注册表 | 典型场景 |
|---|---|---|---|---|---|
| ① | 强类型路由 | 模块 `XxxNavigatorImpl` → `router.push(GameDetailRoute(articleId: id))` | 生成的 `PageRouteInfo` 子类 | 否（编译期绑定页面） | 模块内、或经 Navigator 接口的跨模块跳转 |
| ② | 规范路径 | `pushRoutePath(router, AppRoutePaths.meFavorites)` | 字符串路径 | 否（`router.matcher.match` 精确解析后 push） | 需要按约定路径跳转、未注册时静默降级 |
| ③ | 外部 URL / 全局调用 | `DeepLinkService`（OS 深链）或 `DeepLinkLauncher.launch(url)`（推送/通知/WebView 桥） | `gxk://...`、`https://gxkgame.com/...`、`/path` | 是（`RouteLinkNormalizer` → `RouteUrlRegistry`） | 冷启动深链、站外唤起、应用内主动打开某页 |

> 通路 ③ 的终点不是直接 push 页面，而是调用 `RouteUrlSpec.buildInvoker(locator)` 生成一个 `RouteInvoker`，再由 invoker 调用目标模块的 `Navigator` 方法 —— 因此 ③ 与 ①② 在「怎么跳」上完全复用同一套模块导航器，守卫也只需在 ③ 实现一次。

### 1.2 四层架构图

```mermaid
flowchart TB
    subgraph APP["应用装配层 apps/desktop · apps/mobile"]
        direction TB
        B1["bootstrap() 引导时序"]
        B2["AppRouter 根路由<br/>desktop: 43 条平铺 + 1 Shell(7 Tab 子路由)<br/>mobile: 27 条平铺 + 1 Shell(5 Tab 子路由)"]
        B3["Shell<br/>desktop: AutoTabsRouter + NavigationRail<br/>mobile: AutoTabsRouter + NavigationBar"]
        B4["GxkRouting.install()"]
    end

    subgraph MOD["模块层 packages/modules × 8"]
        direction TB
        M1["XxxModuleRouter<br/>AutoRoute 表（页面归属模块）"]
        M2["XxxNavigator + Impl<br/>对外的跨模块导航契约实现"]
        M3["XxxRouteContributor<br/>URL 契约 RouteUrlSpec 列表"]
        M4["XxxPage 页面"]
        M1 --> M4
        M2 --> M1
        M2 --> M3
    end

    subgraph RT["运行时层 packages/gxk_routing"]
        direction TB
        R1["GxkRouting.install"]
        R2["DeepLinkService"]
        R3["ExternalRouter"]
        R4["CallbackRouteAuthGuard"]
        R5["GetItRouteServiceLocator"]
        R6["ExternalDeepLinkLauncher"]
        R1 --> R3
        R1 --> R4
        R1 --> R5
        R1 --> R6
        R6 --> R3
        R2 --> R6
    end

    subgraph CT["契约层 packages/gxk_contracts"]
        direction TB
        C1["routing/ 路由契约（纯 Dart）<br/>RouteUrlSpec · RouteMetadata · RouteUrlRegistry<br/>RouteParamSpec · ParamCodec · RouteArgs<br/>RouteLinkNormalizer · RouteResolution<br/>RouteAuthGuard · SessionRouteAuthGuard"]
        C2["navigation/ 导航契约与 helper<br/>AppRoutePaths · *Navigator 接口<br/>resolveRouteByPath · pushRoutePath"]
        C3["module/ AppModule 接口"]
    end

    subgraph INFRA["基础设施包"]
        I1["gxk_core（GetIt / injectable / 加解密）"]
        I2["gxk_network / gxk_database / gxk_ui / gxk_l10n"]
    end

    APP --> MOD
    APP --> RT
    APP --> CT
    MOD --> CT
    RT --> CT
    RT --> I1
    CT --> I1
    MOD --> INFRA
```

**一句话原理**：页面与生成路由留在模块内；跨模块只认两种契约（`XxxNavigator` 接口、`AppModule` + `RouteContributor`）；应用层只做「收集 + 合并 + 装配」；`gxk_routing` 是把外部 URL 翻译成模块 Navigator 调用的薄调度器，不 import 任何页面或模块。

---

## 2. 设计目标与约束

| 目标 | 落地手段 | 验证方式 |
|---|---|---|
| 模块间零编译期耦合（不 import 对方页面） | 只依赖 `gxk_contracts` 的 `XxxNavigator` 接口；DI 按接口注入 | 模块 `pubspec.yaml` 无其他模块依赖；`*_navigator_impl_test` 单测 |
| 新增页面不遗漏深链 | 契约与路由表「双清单」由同一组 `AppModule` 驱动，引导测试强制 `spec 集合 == 展平路径集合` | 两端 `bootstrap_test.dart` |
| 外部链接统一一个管线 | 只有 `ExternalRouter` 解析 URL / 判守卫 / 派发；`DeepLinkService` 只负责「何时」，不解析 | `gxk_routing` 12 用例 |
| 守卫声明式、可静态阅读 | 守卫写在 `RouteMetadata`（`requiresAuth`/`requiresAdmin`/`externalDeepLink`），由运行时强制执行 | `external_router_test.dart` 覆盖 7 条分支 |
| 平台差异只在应用外壳 | 两端都用嵌套 `AutoTabsRouter`；mobile 用 `NavigationBar`（5 Tab），desktop 用 `NavigationRail`（6 个常规 Tab + 1 个管理员 Tab）；模块路由表与 Navigator 完全平台无关 | `mobile_shell_test.dart`、`desktop_shell_test.dart` |
| 未注册路由不崩溃 | `pushRoutePath` 未命中为 no-op；`ExternalRouter` 异常收敛为 `targetUnavailable` | 契约测试 + 引导测试 |
| 按路径跳转精确且可预测 | 统一用 `router.matcher.match(path)` 精确匹配（见 §4.8 的 `/` 前缀坑） | 两端引导测试逐一反查 50/32 条路径 |

---

## 3. 分层与依赖结构

### 3.1 四层职责

| 层 | 包 | 只允许依赖 | 不包含 |
|---|---|---|---|
| L1 契约层 | `gxk_contracts` | `gxk_core`、`auto_route`（仅类型）、`freezed_annotation`、`meta` | 页面、业务实现、GetIt 调用、Navigator 实现 |
| L2 运行时层 | `gxk_routing` | `gxk_contracts`、`get_it`、`app_links`、`flutter/foundation` | 任何具体模块、页面、路由表 |
| L3 模块层 | `packages/modules/*` × 8 | `gxk_contracts`、`gxk_core`、`gxk_ui`、`gxk_l10n`，按需 `gxk_network`/`gxk_database` | 其他模块、应用外壳、根路由实现 |
| L4 应用装配层 | `apps/desktop`、`apps/mobile` | 上面全部 + 各模块（仅组合根引用） | 具体业务页面（全部来自模块） |

### 3.2 包级依赖图

```mermaid
flowchart BT
    CORE["gxk_core<br/>GetIt · injectable · 加解密"]
    CTR["gxk_contracts<br/>路由契约 + 导航契约 + 模型 + 仓库接口"]
    ROUT["gxk_routing<br/>ExternalRouter · DeepLinkService · 守卫"]
    NET["gxk_network"]
    DB["gxk_database"]
    UI["gxk_ui"]
    L10N["gxk_l10n"]
    MODS["8 个业务模块<br/>home game discovery community<br/>membership auth system admin"]
    APPS["apps/desktop · apps/mobile"]

    CORE --> CTR
    CORE --> ROUT
    CORE --> NET
    CORE --> DB
    CTR --> ROUT
    CTR --> MODS
    CORE --> MODS
    UI --> MODS
    L10N --> MODS
    NET --> MODS
    DB --> MODS
    ROUT --> APPS
    CTR --> APPS
    MODS --> APPS
    NET --> APPS
    DB --> APPS
    UI --> APPS
    L10N --> APPS
```

核心事实：

- **`gxk_routing` 不依赖任何业务模块**，只依赖 `gxk_contracts` 的路由契约与 `RouteAuthGuard` 抽象（源码不引用 `AuthRepository` / `AuthNavigator` 等业务类型）。它能跳到「某个页面」完全是因为 `GxkRouting.install` 收到了应用层传入的 `Iterable<AppModule>` 与 `RouteAuthGuard`，从中取出每个模块贡献的 `routeSpecs`（依赖注入 + 运行时多态，而非编译期引用）。
- **`gxk_contracts` 不依赖 `gxk_routing`**。契约包不认识「外部路由器」，只定义数据结构与纯函数（注册表、归一化器、精确匹配 helper）。方向是 `gxk_routing → gxk_contracts`。
- **模块之间零依赖**：8 个模块的 `pubspec.yaml` 中没有任何 `gxk_module_*` 相互引用；跨模块协作只经 `gxk_contracts` 的 `XxxNavigator` 接口，实现在各自模块，由 GetIt 装配。
- **应用是唯一组合根**：只有 `apps/*/bootstrap/bootstrap.dart` 与 `di.dart` 知道「有哪些模块」；模块自己不知道应用是谁。
- **`gxk_contracts` 的「纯 Dart」边界要精确理解**：`lib/src/routing/` 下 6 个文件彼此只做相对 import，不 import Flutter / GetIt / auto_route；但 `gxk_contracts` 整包因 `AppModule.routes`（`List<AutoRoute>`）、`AppRoutePaths`/`Navigator` 之外的 `route_path_resolver.dart`（`PageRouteInfo`、`StackRouter`）以及 freezed 模型，pubspec 声明了 `auto_route` 与 `flutter`。即「**routing 子目录是纯 Dart 值语义；整包是带 auto_route 类型契约的共享包**」。

### 3.3 依赖规则清单

| 规则 | 原因 | 违反时的典型后果 |
|---|---|---|
| 模块不得 import 其他模块 | 保证可单独测试、可裁剪（mobile 裁掉 admin） | 循环依赖、裁剪失败 |
| 页面不得直接 `context.router.push` 到别的模块页面 | 绕过 Navigator 契约与 `pushRoutePath` 降级 | 某端未注册页面时抛异常；跨模块强耦合 |
| 运行时层不得 import 模块 / 页面 | 保持 `ExternalRouter` 只认 `RouteUrlSpec` | 运行时与业务双向依赖，循环 |
| 契约层不得依赖 GetIt | `RouteServiceLocator` 抽象由应用侧 `GetItRouteServiceLocator` 实现 | 契约测试需要启动 DI 容器 |
| 导航器注入 `RootStackRouter` 而非 `AppRouter` | 模块不认识应用外壳实现 | 移动端 Tabs 细节泄漏进模块 |
| 守卫只读 `RouteMetadata`，不看 invoker | 策略与执行分离，静态可审 | 无法在派发前拦截、无法测试 |

### 3.4 四处依赖倒置（DIP）点

```mermaid
flowchart LR
    subgraph 上层["调用方（高层策略）"]
        A1["ExternalRouter<br/>gxk_routing"]
        A2["RouteContributor<br/>各模块"]
        A3["XxxNavigatorImpl<br/>各模块"]
        A4["GxkRouting.install<br/>gxk_routing"]
    end
    subgraph 抽象["契约层抽象（gxk_contracts）"]
        I1["RouteServiceLocator<br/>get / isRegistered"]
        I2["RouteInvokerBuilder<br/>(locator) => RouteInvoker"]
        I3["XxxNavigator 接口"]
        I4["AppModule<br/>moduleId / routes / routeContributor"]
    end
    subgraph 底层["底层实现（由应用装配注入）"]
        B1["GetItRouteServiceLocator"]
        B2["spec.buildInvoker 闭包内 locator.get&lt;XxxNavigator&gt;()"]
        B3["各模块 @Singleton(as: XxxNavigator) Impl"]
        B4["GxkModuleX @Singleton 实现"]
    end
    A1 --> I1
    A1 --> I2
    A2 --> I2
    A3 --> I3
    A4 --> I4
    B1 -.实现.-> I1
    B2 -.实现.-> I2
    B3 -.实现.-> I3
    B4 -.实现.-> I4
```

| 倒置点 | 抽象 | 实现 | 收益 |
|---|---|---|---|
| 服务定位 | `RouteServiceLocator` | `GetItRouteServiceLocator` | 契约层不出现 GetIt；测试可传内存替身 |
| 目标调用 | `RouteInvokerBuilder` → `RouteInvoker` | 各 contributor 的闭包 | 注册表只存「怎么找到导航器」，不存页面；惰性解析避免启动期构造 |
| 模块入口 | `AppModule` | `GxkModuleHome` 等 8 个 `@Singleton` | 应用只面向接口收集路由与 URL |
| 模块跳转 | `XxxNavigator` | `XxxNavigatorImpl(@Singleton(as: ...))` | 模块互不 import |

另外两个「测试用倒置」：`AppLinkSource`（`app_links` → 测试替身）、`RouteAuthGuard`（抽象与默认实现 `SessionRouteAuthGuard` 均在契约层；运行时只认这个抽象，组合根注入，测试可替换；`gxk_routing` 因而保持零业务契约类型依赖）。

---

## 4. 契约层：`gxk_contracts`

### 4.1 文件职责

| 文件 | 关键类型 | 职责 |
|---|---|---|
| `routing/param_codec.dart` | `ParamCodec<T>`、`StringParamCodec`、`IntParamCodec`、`BoolParamCodec`、`EnumParamCodec<T>`、`ListParamCodec<T>` | URL 原始字符串 ↔ 强类型值；非法输入必须抛 `FormatException`；`decodeAll(Iterable<String>)` 支持重复 query key 逐项解码 |
| `routing/route_param_spec.dart` | `ParamLocation(path/query)`、`RouteParamSpec<T>`、`RouteArgs` | 参数声明（位置、编解码、必填、默认值）与解码后的强类型参数包 |
| `routing/route_metadata.dart` | `RouteMetadata` | 守卫与归属声明：`moduleId` / `requiresAuth` / `requiresAdmin` / `externalDeepLink` |
| `routing/route_resolution.dart` | `RouteFailureReason`（7 值）、`RouteResolution` sealed（`RouteMatched` / `RouteFailure`） | 解析结果与失败原因枚举 |
| `routing/route_url_spec.dart` | `RouteServiceLocator`、`RouteInvoker`、`RouteInvokerBuilder`、`RouteUrlSpec`、`RouteContributor` | 单条 URL 契约 + 构造期校验 + `buildUrl` 反向渲染 |
| `routing/route_url_registry.dart` | `RouteUrlRegistry` | 排序 + 匹配 + 解码 + 失败收敛的纯函数注册表 |
| `routing/route_link_normalizer.dart` | `RouteLinkNormalizer` | 三种链接形态 → 应用内路径；站点 host 白名单 + scheme 白名单 |
| `routing/route_auth_guard.dart` | `RouteAuthGuard` | 守卫抽象（`isLoggedIn` / `isAdmin` / `redirectToLogin`） |
| `routing/session_route_auth_guard.dart` | `SessionRouteAuthGuard` | 基于 `RouteServiceLocator` 的会话守卫默认实现（惰性解析 `AuthRepository` / `AuthNavigator`） |
| `navigation/app_route_paths.dart` | `AppRoutePaths` | 全应用唯一规范路径常量表 + 拼接 helper |
| `navigation/app_navigators.dart` | 8 个 `XxxNavigator` 接口 | 跨模块导航契约（方法签名即能力清单） |
| `navigation/route_path_resolver.dart` | `resolveRouteByPath`、`pushRoutePath` | 按规范路径精确解析并 push/replace |
| `module/app_module.dart` | `AppModule` | 模块描述：`moduleId` + `routes` + `routeContributor` |

### 4.2 类图

```mermaid
classDiagram
    class ParamCodec~T~ {
        <<interface>>
        +decode(String raw) T
        +encode(T value) String
    }
    class RouteParamSpec~T~ {
        +String name
        +ParamLocation location
        +ParamCodec~T~ codec
        +bool isRequired
        +T defaultValue
        +decode(String raw) T
        +encode(Object? value) String
    }
    class RouteArgs {
        -Map~String,Object?~ _values
        +get~T~(String name) T
        +getOrNull~T~(String name) T?
        +has(String name) bool
        +toMap() Map
    }
    class RouteMetadata {
        +String moduleId
        +bool requiresAuth
        +bool requiresAdmin
        +bool externalDeepLink
    }
    class RouteUrlSpec {
        +String pattern
        +List~RouteParamSpec~ params
        +RouteInvokerBuilder buildInvoker
        +RouteMetadata metadata
        +patternSegments List~String~
        +staticSegmentCount int
        +buildUrl(RouteArgs args) String
    }
    class RouteContributor {
        <<interface>>
        +routeSpecs List~RouteUrlSpec~
    }
    class RouteUrlRegistry {
        +specs List~RouteUrlSpec~
        +resolve(String rawUrl) RouteResolution
    }
    class RouteResolution {
        <<sealed>>
    }
    class RouteMatched {
        +RouteUrlSpec spec
        +RouteArgs args
    }
    class RouteFailure {
        +RouteFailureReason reason
        +String? detail
    }
    class RouteServiceLocator {
        <<interface>>
        +get~T~() T
        +isRegistered~T~() bool
    }
    ParamCodec~T~ <|.. StringParamCodec
    ParamCodec~T~ <|.. IntParamCodec
    ParamCodec~T~ <|.. BoolParamCodec
    ParamCodec~T~ <|.. EnumParamCodec
    ParamCodec~T~ <|.. ListParamCodec
    RouteParamSpec~T~ --> ParamCodec~T~
    RouteUrlSpec "1" o-- "*" RouteParamSpec
    RouteUrlSpec --> RouteMetadata
    RouteUrlSpec --> RouteServiceLocator : buildInvoker(locator)
    RouteContributor <|.. HomeRouteContributor
    RouteContributor <|.. GameRouteContributor
    RouteContributor <|.. AdminRouteContributor
    RouteUrlRegistry "1" o-- "*" RouteUrlSpec
    RouteUrlRegistry ..> RouteResolution : resolve()
    RouteResolution <|-- RouteMatched
    RouteResolution <|-- RouteFailure
    RouteMatched "1" --> "1" RouteUrlSpec
    RouteMatched "1" --> "1" RouteArgs
    RouteUrlSpec ..> RouteArgs : buildUrl(args)
```

### 4.3 参数管线：从 URL 文本到强类型实参

```mermaid
flowchart LR
    A["URL 片段<br/>articleId=42 或 keyword=%E6%82%9F%E7%A9%BA"] --> B["Uri.pathSegments / queryParametersAll<br/>（已 percent-decode）"]
    B --> C{"query key 取值"}
    C -- "重复出现" --> D["非空值列表<br/>['a,b', 'c']"]
    C -- "单次出现" --> E["单值列表 [raw]"]
    D --> F["RouteParamSpec.decodeAll(values)<br/>→ ParamCodec.decodeAll"]
    E --> F
    F --> G{"成功?"}
    G -- 是 --> H["写入 Map 值：<br/>String / int / bool / Enum / List"]
    G -- "FormatException" --> I["RouteFailure(paramTypeMismatch,<br/>'name: message')"]
    H --> J["RouteArgs(不可变 Map)"]
    J --> K["invoker(args)<br/>args.get~T~('name')"]
    K --> L["Navigator 方法<br/>强类型形参"]
```

规则表：

| 场景 | 行为 | 结果 |
|---|---|---|
| path 参数缺失 / 为空 | 忽略 `defaultValue`，直接失败 | `RouteFailure(missingParam)` |
| 必填 query 缺失 | 同上 | `RouteFailure(missingParam)` |
| 可选 query 缺失且有默认值 | 写入 `defaultValue` | 继续 |
| 可选 query 缺失且无默认值 | 不写入 | invoker 用 `getOrNull` |
| 值无法解码（如 `?days=abc`） | codec 抛 `FormatException`，registry 捕获 | `RouteFailure(paramTypeMismatch)` |
| `RouteArgs.get<T>` 名不存在 | 抛 `StateError` | 属编码错误，测试期暴露 |
| `RouteArgs.get<T>` 类型不符 | 抛 `StateError` | 同上 |
| 查询串带未声明的 key（如 `?fromSearch=true`） | 忽略，不报错 | 兼容外部分享链接附带来源标记 |
| 重复 query key（如 `?id=1&id=2`） | `decodeAll(nonEmpty)` 把 `List<String>` 逐项交给 codec | `ListParamCodec` 逐项解码，含分隔符的值（如 `label=a,b&label=c` → `['a,b','c']`）不会被误拆；非列表 codec 继承默认 `join(',')` 行为 |
| `buildUrl(args)` 缺少 path 参数值 | 抛 `StateError('Missing value for path parameter ...')` | 反向渲染期暴露 |

`buildUrl` 的用途：往返测试（`resolve(buildUrl(args)) == args`）以及将来分享链接生成。它只渲染 path 段（每段 `Uri.encodeComponent`）与 `ParamLocation.query` 的参数，query 值为 `null` 时跳过。

### 4.4 `RouteUrlSpec` 构造期校验

`RouteUrlSpec` 构造时执行 `_validatePattern()`，把契约错误前移到「模块加载即失败」：

| 校验 | 失败抛出 |
|---|---|
| `pattern` 必须以 `/` 开头 | `ArgumentError('must start with "/"')` |
| 参数名不得重复 | `ArgumentError('Duplicate route parameter ...')` |
| `:` 后至少 1 个字符 | `ArgumentError('Empty path parameter ...')` |
| 每个 `:name` 占位符必须有同名 `ParamLocation.path` 参数声明 | `ArgumentError('Path placeholder ":name" needs a path RouteParamSpec ...')` |
| path 参数必须 `isRequired: true` | `ArgumentError('Path parameter "name" must be required')` |
| 声明为 path 的参数必须真的出现在 pattern 中 | `ArgumentError('Path parameter "name" is not present ...')` |

即：**pattern 里 `:xxx` 与 `params` 里的 path 声明必须一一对应**，不允许悬空占位符，也不允许声明了却没用的 path 参数。query 参数不要求必填；默认值仅在允许缺省时有意义。

### 4.5 `RouteMetadata`：声明式守卫

| 字段 | 默认 | 语义 | 执行方 |
|---|---|---|---|
| `moduleId` | 必填 | 归属模块，应与 `AppModule.moduleId` 一致 | 诊断/测试/埋点 |
| `requiresAuth` | `false` | 需要已登录会话 | `ExternalRouter`（未登录 → 登录页 + `RouteLoginRequired`），**仅对外部入口③生效** |
| `requiresAdmin` | `false` | 需要 `AuthUser.isAdmin`（同时要求 `requiresAuth` 语义） | `ExternalRouter`（非管理员 → `RouteOpenFailed(forbidden)`） |
| `externalDeepLink` | `true` | 是否允许来自 OS / 站外链接打开 | `ExternalRouter`（`fromExternal && !flag` → `externalDisabled`） |

当前策略分布：`requiresAuth` 用于 membership 除 `/me` 外 8 条 + auth 的 `/me/profile` + admin 全部 18 条；`externalDeepLink: false` 用于 `/me/profile` 与 admin 全部；`requiresAuth && requiresAdmin` 仅 admin。

> 设计取舍：**守卫只在 URL 通路（③）强制执行**。①② 是应用内代码主动跳转，服务端接口本身另有鉴权；页面级登录态检查由页面/Provider 自身处理（如个人中心展示登录引导）。这是「URL 是公开可构造输入，必须在外层拦；应用内调用是受信代码」的边界划分。

### 4.6 `RouteUrlRegistry`：纯函数解析原理

排序（构造时一次性）按三元组比较：

1. `staticSegmentCount` 降序 —— 静态段越多越具体；
2. 段数（`segmentCount`）降序；
3. 声明顺序升序（稳定）。

于是 `/games/hot`（2 静态段）永远排在 `/games/:articleId`（1 静态段）之前；`/discover/topics` 先于 `/discover/topics/:topicKey` 被尝试，但两者段数不同不会互相遮蔽；`/` 只匹配 `/`。

```mermaid
flowchart TD
    S["resolve(rawUrl)"] --> E{"input.trim().isEmpty?"}
    E -- 是 --> F0["RouteFailure(noMatch, 'empty url')"]
    E -- 否 --> U{"Uri.tryParse 成功?"}
    U -- 否 --> F1["RouteFailure(noMatch, input)"]
    U -- 是 --> P["pathSegments = 非空段列表<br/>queryAll = queryParametersAll"]
    P --> L["按排序后的 specs 逐条尝试"]
    L --> N["下一 spec：段数不相等?"]
    N -- 是 --> L
    N -- 否 --> M{"逐段比较：静态段相等<br/>或为 :占位符?"}
    M -- 否 --> L
    M -- 是 --> D["_decode：遍历 spec.params"]
    D --> R{"参数 raw 为空?"}
    R -- 必填 --> FF["RouteFailure(missingParam)"]
    R -- 可选且有默认值 --> DV["取 defaultValue 写入 values"] --> R2
    R -- 可选无默认值 --> R2["继续下一个参数"]
    DV --> R2
    R2 --> DEC["param.decode(raw)"]
    DEC -- 成功 --> NV["写入 values"] --> DONE{"还有参数?"}
    DONE -- 是 --> D
    DONE -- 否 --> OK["RouteMatched(spec, RouteArgs)"]
    DEC -- FormatException --> TM["RouteFailure(paramTypeMismatch)"]
    FF --> REC["记录 firstFailure（仅第一条）"]
    TM --> REC
    REC --> L
    L -- 遍历结束 --> END{"firstFailure 存在?"}
    END -- 是 --> RET1["返回 firstFailure"]
    END -- 否 --> RET2["RouteFailure(noMatch, input)"]
```

要点：

- 「形状匹配、参数解码失败」时**不会立即返回失败**，而是记下第一条失败并继续尝试后续 spec；只有全部失败才返回第一条失败原因。这样 `firstFailure` 能给出比 `noMatch` 更有信息量的原因（如 `missingParam`）。
- 整个 `resolve` 无副作用、不读 DI、不依赖 Flutter Binding，因此可在纯 Dart 测试中毫秒级覆盖。
- `RouteFailureReason.unauthorized` 当前不由 `ExternalRouter` 返回（未登录走 `RouteLoginRequired` 结果类 + 重定向），保留给未来「静默失败」策略或其它调用方。

### 4.7 `RouteLinkNormalizer`：链接形态归一化

| 输入 | 归一化结果 | 说明 |
|---|---|---|
| `/games/42?from=search` | `/games/42?from=search` | 必须无 scheme、无 authority；否则 `null` |
| `gxk://games/93ouaatos4c0?fromSearch=true` | `/games/93ouaatos4c0?fromSearch=true` | `scheme == gxk`，`host + path` 拼接 |
| `gxk://me/favorites` | `/me/favorites` | host=`me`、path=`/favorites` |
| `gxk://`（host 空 path `/`） | `/` | 落到首页 |
| `https://gxkgame.com/games/42` | `/games/42` | 仅 `gxkgame.com` / `www.gxkgame.com` |
| `http://...` 同域 | 同上 | http/https 均接受 |
| `https://evil.com/games/42`、`https://gxkgame.com.evil.com/games/42`、`mailto:`、`tel:`、空串、`gxk:games/42`（缺 `//`） | `null` | host 白名单精确匹配，防仿冒域名与开放重定向；交由上层报 `noMatch`（`ExternalRouter` 为 `unsupported link shape`） |
| `gxk://evil/games/42` | `/evil/games/42` | 自定义 scheme 的 host 被并入第一路径段，保留为不可匹配路径；`RouteUrlRegistry` 报 `noMatch`，不会落到 `/games/:articleId` |
| 路径含中文或 `%E5%8A%A0` | 逐段 `Uri.encodeComponent` 后重组 | 保证 `&`、`/` 等不会破坏 path 段边界；query 原样保留 |
| 末尾 `/` | `Uri.pathSegments` 不含空段，尾斜杠被折叠 | `/games/` → `/games` |

归一化只做「形态转换」，不做模式匹配、不做守卫，也不认 `AppRoutePaths`。

### 4.8 按路径精确导航 helper（一次真实事故的固化）

```dart
// packages/gxk_contracts/lib/src/navigation/route_path_resolver.dart
PageRouteInfo? resolveRouteByPath(RoutingController router, String path) {
  final List<RouteMatch>? matches = router.matcher.match(path); // 默认精确匹配
  if (matches == null || matches.isEmpty) return null;
  return PageRouteInfo.fromMatch(matches.last);
}

Future<void> pushRoutePath(StackRouter router, String path, {bool replace = false}) async {
  final PageRouteInfo? route = resolveRouteByPath(router, path);
  if (route == null) return;              // 未注册 → 静默 no-op（mobile 无 admin 页）
  if (replace) { await router.replace<void>(route); } else { await router.push<void>(route); }
}
```

**为什么不用 `RoutingController.buildPageRoute(path)`**：它默认 `includePrefixMatches: true` 并返回**第一个**匹配；首页 `/` 是所有路径的前缀且注册在最前，于是 `buildPageRoute('/login')`、`buildPageRoute('/me/favorites')`、`buildPageRoute('/games/xxx')` 全部返回 `HomeRoute`。真机表现为「未登录打开 `gxk://me/favorites` 后叠出第二个首页（带返回箭头）」。
**修复原理**：`RouteMatcher.match` 默认精确匹配（`/games/hot` 命中 `HotRankRoute` 而非 `/games/:articleId`；`/` 仅匹配 `/`），再由 `PageRouteInfo.fromMatch` 还原为页面路由信息。签名细节：`resolveRouteByPath` 接收 `RoutingController`（`context.router` 与 `RootStackRouter` 都满足），`pushRoutePath` 接收 `StackRouter` —— 因为 `push`/`replace` 定义在 `StackRouter` 上，且只有 `StackRouter` 才有栈内 Tab 拦截所需的 `_findStackScope` 行为。

> 现有调用方：auth / community / membership / system / home / discovery / admin 七个模块的 Navigator（`pushRoutePath`）、`profile_page.dart`、`admin_scaffold.dart`，以及双端外壳的 `_openPath`（均调用 `pushRoutePath(rootRouter, path)`）。game 模块用强类型 `GameDetailRoute(...)` 等生成类。两端 `AppRouter.push/pushPath` 拦截 Tab 根，切 Tab 不产生新的 root 栈帧。

### 4.9 路径常量与模块本地路径

- `AppRoutePaths` 是共享路径的唯一来源：`home('/')`、`gameList('/games')`、`gameDetail('/games/:articleId')`、`hotRank('/games/hot')`、`login('/login')`…… 共 50 余个常量与 5 个拼接 helper（`gameDetailOf`、`discoverTopicOf`、`searchOf`、`gamesOf`、`adminEditOf`）。
- 拼接 helper 负责 `Uri.encodeComponent`（如 `searchOf('悟空')` → `/search?keyword=%E6%82%9F%E7%A9%BA`）。
- 模块私有路径放模块自己的 `*_route_paths.dart`，避免为每个页面改动共享契约包：`MembershipRoutePaths.meOrders = '/me/orders'`、`CommunityRoutePaths`、`AdminRoutePaths`（含 `editDetail = '/admin/edit/:articleId'`、`activationList`、`favorites`、`downloads`、`person` 与 `entries` 列表）。`AdminRoutePaths` 的多数常量转发到 `AppRoutePaths.admin*`，仅共享契约缺失的才在本地声明。

---

## 5. 运行时层：`gxk_routing`

### 5.1 组件与依赖

| 组件 | 文件 | 依赖 | 职责 |
|---|---|---|---|
| `GxkRouting.install` | `src/gxk_routing.dart` | GetIt、契约、外部注入的 `RouteAuthGuard` | 聚合 `routeSpecs` → 构造并注册运行期单例 |
| `ExternalRouter` | `src/external_router.dart` | 注册表、`RouteServiceLocator`、`RouteAuthGuard` | 归一化 → 解析 → 守卫 → 生成并调用 invoker；返回 sealed 结果 |
| `RouteOpenResult` 族 | 同上 | — | `RouteOpened` / `RouteLoginRequired(returnTo)` / `RouteOpenFailed(reason, detail)` |
| `DeepLinkLauncher` / `ExternalDeepLinkLauncher` | 同上 | `ExternalRouter` | 全局主动入口接口 + 默认实现 |
| `RouteAuthGuard` | `gxk_contracts/src/routing/route_auth_guard.dart` | — | `isLoggedIn` / `isAdmin` / `redirectToLogin` 守卫抽象 |
| `CallbackRouteAuthGuard` | `src/route_auth_guard.dart` | `RouteAuthGuard` | 回调式守卫，供组合根把应用会话能力注入运行时 |
| `AppLinkSource` / `AppLinksSource` | `src/deep_link_service.dart` | `app_links` | OS 链接来源抽象 + 默认适配 |
| `DeepLinkService` | 同上 | `AppLinkSource`、`DeepLinkLauncher` | 订阅/冷启动读取/去重/异常隔离/释放 |
| `GetItRouteServiceLocator` | `src/get_it_route_service_locator.dart` | GetIt | 把容器适配成 `RouteServiceLocator` |

包外依赖仅：`gxk_contracts`、`get_it`、`app_links`、`flutter/foundation`（只用于 `debugPrint`）。`gxk_routing` 源码**不引用任何业务契约类型**（`AuthRepository` / `AuthNavigator` 等只出现在 `gxk_contracts` 的默认守卫实现和两端组合根）；`DeepLinkService` 本身不 import Flutter，可纯 Dart 测试。

### 5.2 `ExternalRouter.open` 决策流程

```mermaid
flowchart TD
    A["open(rawUrl, fromExternal)"] --> B["RouteLinkNormalizer.toRoutePath(rawUrl)"]
    B --> C{"path == null?"}
    C -- 是 --> F1["RouteOpenFailed(noMatch,<br/>'unsupported link shape')"]
    C -- 否 --> D["registry.resolve(path)"]
    D --> E{"解析结果"}
    E -- "RouteFailure(reason, detail)" --> F2["RouteOpenFailed(reason, detail)"]
    E -- "RouteMatched(spec, args)" --> G{"fromExternal &&<br/>!metadata.externalDeepLink?"}
    G -- 是 --> F3["RouteOpenFailed(externalDisabled,<br/>'external deep link disabled for pattern')"]
    G -- 否 --> H{"requiresAuth &&<br/>!guard.isLoggedIn?"}
    H -- 是 --> I["await guard.redirectToLogin(returnTo: path)"]
    I --> J["RouteLoginRequired(rawUrl, returnTo: path)"]
    H -- 否 --> K{"requiresAdmin &&<br/>!guard.isAdmin?"}
    K -- 是 --> F4["RouteOpenFailed(forbidden,<br/>'admin role required for pattern')"]
    K -- 否 --> L["invoker = spec.buildInvoker(locator)"]
    L --> M["await invoker(args)"]
    M --> N{"抛异常?"}
    N -- 否 --> O["RouteOpened(rawUrl, spec, args)"]
    N -- 是 --> F5["RouteOpenFailed(targetUnavailable, '$error')"]
    F1 & F2 & F3 & F4 & F5 --> Z["_fail：构造 RouteOpenFailed<br/>→ onFailure 回调（install 时 debugPrint）→ 返回"]
```

守卫判定顺序是固定的，且具有语义：

1. **形态不合法** → `noMatch`，不做任何解析；
2. **无匹配 / 参数错误** → 透传注册表的 `missingParam` / `paramTypeMismatch`；
3. **外部链接开关**优先于登录判断 —— 管理后台这类页面即使未登录，从站外打开也只得到 `externalDisabled`，不会泄露「该路径存在且需要登录」；
4. **登录**：`requiresAuth` 且未登录 → 调 `redirectToLogin(returnTo: path)` 后返回 `RouteLoginRequired`，**不抛异常**（调用方/analytics 可区分「已打开」「需要登录」「失败」）；
5. **管理员**：已登录但非管理员 → `forbidden`；
6. **执行**：`buildInvoker(locator)` 与 `invoker(args)` 都在 try 内，闭包内取不到服务、Navigator 抛错等统一收敛为 `targetUnavailable`。

`fromExternal` 的语义：`DeepLinkService` 收到 OS 链接时传 `true`；应用内 `DeepLinkLauncher.launch(url)` 默认 `false`（即使按钮传的是 `gxk://...` 也当内部主动调用，允许打开 `externalDeepLink: false` 的内部页，但仍受 `requiresAuth`/`requiresAdmin` 约束）。这是刻意的：内部入口（如会员页跳 `/me/profile`）不应被「禁止外部深链」挡住。

### 5.3 返回模型（sealed）

```mermaid
classDiagram
    class RouteOpenResult {
        <<sealed>>
        +String url
    }
    class RouteOpened {
        +RouteUrlSpec spec
        +RouteArgs args
    }
    class RouteLoginRequired {
        +String? returnTo
    }
    class RouteOpenFailed {
        +RouteFailureReason reason
        +String? detail
    }
    RouteOpenResult <|-- RouteOpened
    RouteOpenResult <|-- RouteLoginRequired
    RouteOpenResult <|-- RouteOpenFailed
```

`RouteLoginRequired.returnTo` 已记录目标路径（归一化后的 `/path?query`），**当前登录成功后不会自动回跳**，是下一步演进项（§12）。

### 5.4 守卫与循环依赖的规避

`SessionRouteAuthGuard` 定义在契约层，只持有 `RouteServiceLocator`，每次访问时惰性解析；两端组合根把它作为 `RouteAuthGuard` 注入 `GxkRouting.install`：

```dart
AuthRepository? get _auth =>
    _locator.isRegistered<AuthRepository>() ? _locator.get<AuthRepository>() : null;
bool get isLoggedIn => _auth?.currentSession != null;
bool get isAdmin => _auth?.currentSession?.user.isAdmin ?? false;
Future<void> redirectToLogin({String? returnTo}) async {
  if (!_locator.isRegistered<AuthNavigator>()) return;
  await _locator.get<AuthNavigator>().openLogin();
}
```

为什么这样写：

- `gxk_routing` 若直接 import `AuthRepository` 类型或 `gxk_module_auth` 包会破坏「运行时零业务依赖」；`gxk_contracts` 暴露了 `AuthRepository` / `AuthNavigator` 抽象，而实现由 `gxk_module_auth` 注册在 GetIt 里，运行时按类型查容器即可。
- 用 `isRegistered` 兜底：在未注册 auth 的精简组合（或测试子集）里 `isLoggedIn` 为 `false`、`isAdmin` 为 `false`、`redirectToLogin` 为 no-op，不抛 `StateError`。
- `redirectToLogin` 的 `returnTo` 形参目前未使用（`AuthNavigator.openLogin()` 无参）；保留参数位为回跳预留。

### 5.5 `DeepLinkService`：只负责「何时」，不负责「是什么」

```mermaid
sequenceDiagram
    autonumber
    participant Main as main() / 调用方
    participant Svc as DeepLinkService
    participant Src as AppLinkSource(app_links)
    participant OS as 操作系统
    participant L as ExternalDeepLinkLauncher
    participant R as ExternalRouter

    Main->>Svc: start()（addPostFrameCallback 后）
    Svc->>Svc: 已 started? 是则直接返回（幂等）
    Svc->>Src: uriLinkStream.listen(_handleUri)
    Src-->>Svc: 后续热启动链接 Uri
    Svc->>Src: await getInitialLink()
    alt 成功且有值
        Src-->>Svc: 冷启动 Uri
        Svc->>Svc: _handleUri(uri)
    else getInitialLink 抛异常
        Svc->>Svc: onError 上报
        Svc->>Src: await getLatestLink()（回退）
        Src-->>Svc: 最近链接 / null / 再抛也上报
    end

    Note over Svc: _handleUri：raw = uri.toString()<br/>_handled 是 Set<String>，已见则丢弃（进程内去重）
    Svc->>L: unawaited(launch(raw, fromExternal: true))
    L->>R: open(raw, fromExternal: true)
    R-->>L: RouteOpenResult
    Note over L,R: 异常在 _dispatch try/catch 内上报 onError，不打断流
    OS-->>Svc: 应用运行中再次唤起 → uriLinkStream 事件
    Svc->>L: 同上（同一 raw 只处理一次）
    Main->>Svc: dispose()
    Svc->>Src: cancel subscription
    Svc->>Svc: 清空 _handled、_started=false
```

设计要点：

- **启动时机**：`GxkRouting.install` 只注册不启动；`main()` 在 `runApp` 后的 `addPostFrameCallback` 里 `GetIt.I<DeepLinkService>().start()`，确保 Navigator 已挂载、路由表已构建（`AppRouter._layout` 首次访问才构建）。
- **为何不用 auto_route 自带深链**：`MaterialApp.router` 的 `router.config(deepLinkBuilder: ...)` 固定返回 `DeepLink.defaultPath`（只打印一行日志），把 OS 链接全部让给 `DeepLinkService → ExternalRouter`。否则 auto_route 会在启动早期用平台链接自行匹配路由，此时路由表/DI 可能尚未就绪，且会绕过 `RouteMetadata` 守卫与登录重定向。
- **冷启动兜底**：部分平台 `getInitialLink` 可能抛错或返回空，异常时回退 `getLatestLink()`。
- **去重策略**：同一 `raw` 字符串在进程内只分发一次（`Set<String>`）；`dispose` 才清空。取舍见 §12。
- **异常隔离**：`listen` 的 `onError`、`_dispatch` 的 try/catch 都只上报 `onError` 回调，不影响后续链接。
- **`unawaited`**：链接事件不阻塞流监听；`ExternalRouter` 内部的 `await` 顺序执行，所以两个不同链接仍按到达顺序处理（单线程事件循环 + 顺序 await 链）。

### 5.6 `GxkRouting.install` 装配清单

```dart
// 应用组合根（apps/*/lib/bootstrap/bootstrap.dart）
GxkRouting.install(
  getIt: getIt,
  modules: _registeredModules(),
  authGuard: SessionRouteAuthGuard(GetItRouteServiceLocator(getIt)),
);

// gxk_routing 内部
static RouteUrlRegistry install({
  required GetIt getIt,
  required Iterable<AppModule> modules,
  required RouteAuthGuard authGuard,
}) {
  final RouteUrlRegistry registry = RouteUrlRegistry(<RouteUrlSpec>[
    for (final AppModule module in modules) ...module.routeContributor.routeSpecs,
  ]);
  final RouteServiceLocator locator = GetItRouteServiceLocator(getIt);
  final ExternalRouter externalRouter = ExternalRouter(
    registry: registry,
    locator: locator,
    authGuard: authGuard,
    onFailure: (RouteOpenFailed failure) => debugPrint(...),
  );
  final ExternalDeepLinkLauncher launcher = ExternalDeepLinkLauncher(externalRouter);
  getIt.registerSingleton<RouteUrlRegistry>(registry);
  getIt.registerSingleton<ExternalRouter>(externalRouter);
  getIt.registerSingleton<DeepLinkLauncher>(launcher);
  getIt.registerSingleton<DeepLinkService>(DeepLinkService(source: AppLinksSource(), launcher: launcher));
  return registry;
}
```

| 注册类型 | 实例 | 使用方 |
|---|---|---|
| `RouteUrlRegistry` | 聚合 50 条 spec 并已排序 | `ExternalRouter`、测试、诊断 |
| `ExternalRouter` | 带守卫与失败日志 | `ExternalDeepLinkLauncher`、测试 |
| `DeepLinkLauncher` | `ExternalDeepLinkLauncher` | 应用内主动跳转（通知/WebView/推送） |
| `DeepLinkService` | `AppLinksSource` + launcher | `main()` 启动、生命周期管理 |

注意 `modules` 是**已构造的 `Iterable<AppModule>`**（两端 `_registeredModules()` 从 GetIt 取出 `GxkModuleX` 单例），所以必须在 `configureDependencies()` 之后调用。

---

## 6. 模块层：`AppModule` 与 8 模块贡献

### 6.1 `AppModule` 契约

```dart
abstract interface class AppModule {
  String get moduleId;                 // 稳定唯一 id：home/game/discovery/community/membership/auth/system/admin
  List<AutoRoute> get routes;          // 模块自有页面路由表（生成的 *.gr.dart）
  RouteContributor get routeContributor; // 对外 URL 契约
}
```

一个 `AppModule` 同时喂给两个消费者：`AppRouter` 合并 `routes`；`GxkRouting.install` 聚合 `routeContributor.routeSpecs`。因此「页面注册」与「URL 注册」共享同一份模块清单 —— 这是双清单校验能成立的前提。

### 6.2 模块内部分层

```mermaid
flowchart TB
    subgraph MODULE["packages/modules/gxk_module_X"]
        direction TB
        DESC["GxkModuleX implements AppModule<br/>@Singleton()"]
        ROUTER["XxxModuleRouter extends RootStackRouter<br/>@AutoRouterConfig replaceInRouteName: Page,Route"]
        GR["xxx_module_router.gr.dart<br/>生成的 XxxRoute / XxxRoute.page"]
        PAGES["presentation/pages/*.dart"]
        CONTRIB["routing/xxx_route_contributor.dart<br/>RouteUrlSpec 列表"]
        NAVI["navigation/xxx_navigator.dart<br/>接口（模块对外导出的能力）"]
        NAVII["navigation/xxx_navigator_impl.dart<br/>@Singleton(as: XxxNavigator)"]
        DI["di/module_injection.dart<br/>@InjectableInit.microPackage()"]
        DIEXP["di/module_injection.module.dart<br/>生成的 GxkModuleXPackageModule"]

        DESC --> ROUTER
        DESC --> CONTRIB
        ROUTER --> GR
        GR --> PAGES
        CONTRIB --> NAVI
        NAVII -.实现.-> NAVI
        NAVII --> ROUTER
        DI --> DIEXP
        DIEXP --> DESC
        DIEXP --> NAVII
    end
```

- `XxxModuleRouter` 是模块内声明的 `RootStackRouter`，**从不直接挂到 `MaterialApp.router`**；它的 `routes` 只被 `GxkModuleX.routes` 取出并合并进应用 `AppRouter`。它存在的意义是让 auto_route 代码生成器在模块包内生成 `XxxRoute` 类（`part 'xxx_module_router.gr.dart'`）。
- `XxxNavigatorImpl` 注入的是**应用注册在 GetIt 的 `RootStackRouter`**（即 `AppRouter` 单例），而不是 `XxxModuleRouter`。两种写法：强类型 `_router.push<void>(GameDetailRoute(articleId: articleId))` 或 `pushRoutePath(_router, path)`。
- `GxkModuleX` 与 `XxxNavigatorImpl` 都是 `@Singleton`，由各模块微包 `GxkModuleXPackageModule` 在 `configureDependencies()` 时注册；应用 `di.dart` 只维护 `ExternalModule(...)` 列表。

### 6.3 50 条 URL 映射总表

> 8 个模块合计 50 条 `RouteUrlSpec`；desktop 注册全部 8 模块（50 条 / 50 页），mobile 不注册 admin（32 条 / 32 页）。两端 `bootstrap_test` 断言 `spec 模式集合 == 合并路由树展平路径集合`。

| 模块 | spec 数 | 模式（pattern） | 目标 Navigator 方法 | 守卫（`RouteMetadata`） |
|---|---|---|---|---|
| **home** | 1 | `/` | `HomeNavigator.toHome` | 无 |
| **game** | 4 | `/search?keyword` | `openSearch(keyword)` | 无 |
| | | `/games?keyword&cateId` | `openGameList(keyword, categoryId)` | 无 |
| | | `/games/hot` | `openHotRank()` | 无 |
| | | `/games/:articleId` | `openGameDetail(articleId)` | 无 |
| **discovery** | 6 | `/discover` | `openDiscover()` | 无 |
| | | `/discover/rank` | `openRank()` | 无 |
| | | `/discover/recommend` | `openRecommend()` | 无 |
| | | `/discover/topics` | `openTopics()` | 无 |
| | | `/discover/topics/:topicKey` | `openTopic(topicKey)` | 无 |
| | | `/discover/music` | `openMusic()` | 无 |
| **community** | 4 | `/community` | `openCommunity()` | 无 |
| | | `/community/notes` | `openNotes()` | 无 |
| | | `/community/faq` | `openFaq()` | 无 |
| | | `/community/about` | `openAbout()` | 无 |
| **membership** | 9 | `/me` | `openMe()` | 无（Tab 根） |
| | | `/me/favorites` | `openFavorites()` | `requiresAuth` |
| | | `/me/downloads` | `openDownloads()` | `requiresAuth` |
| | | `/me/orders` | `openOrders()` | `requiresAuth` |
| | | `/membership/checkin` | `openCheckin()` | `requiresAuth` |
| | | `/membership/lottery` | `openLottery()` | `requiresAuth` |
| | | `/membership/limited-lottery` | `openLimitedLottery()` | `requiresAuth` |
| | | `/membership/activate` | `openActivate()` | `requiresAuth` |
| | | `/membership/support` | `openSupport()` | `requiresAuth` |
| **auth** | 4 | `/login` | `openLogin()` | 无 |
| | | `/register` | `openRegister()` | 无 |
| | | `/forgot-password` | `openForgotPassword()` | 无 |
| | | `/me/profile` | `openProfile()` | `requiresAuth` + `externalDeepLink: false` |
| **system** | 4 | `/system/about` | `openAbout()` | 无 |
| | | `/system/support` | `openSupport()` | 无 |
| | | `/system/game-box` | `openGameBox()` | 无 |
| | | `/settings` | `openSettings()` | 无 |
| **admin**（desktop-only） | 18 | `/admin` | `openAdminHome()` | `requiresAuth` + `requiresAdmin` + `externalDeepLink: false` |
| | | `/admin/games`、`/admin/drafts`、`/admin/recycle`、`/admin/edit`、`/admin/patch` | `openGames`、`openDrafts`、`openRecycle`、`openArticleEdit()`、`openPatch` | 同上 |
| | | `/admin/edit/:articleId` | `openArticleEdit(articleId)` | 同上 |
| | | `/admin/statistics?days`（int，默认 7） | `openStatistics(days)` | 同上 |
| | | `/admin/topics`、`/admin/note-audit`、`/admin/activation`、`/admin/activation/list` | `openTopics`、`openNoteAudit`、`openActivationGenerate`、`openActivationList` | 同上 |
| | | `/admin/orders`、`/admin/users`、`/admin/devices`、`/admin/favorites`、`/admin/downloads`、`/admin/person` | `openOrders`、`openUsers`、`openDevices`、`openFavorites`、`openDownloads`、`openPerson` | 同上 |

模块 spec 数的来源与页面数完全对应：home 1 页、game 4 页、discovery 6 页、community 4 页、membership 9 页、auth 4 页、system 4 页、admin 18 页（`AdminRoutePaths.entries` 列出 16 个后台二级入口，加上 `/admin` 首页与 `/admin/edit/:articleId` 详情共 18 条路由；其中 `openArticleEdit` 无参入口与带 `articleId` 的详情入口共享同一页面，但 URL 契约拆成两条，`buildInvoker` 分别调用 `navigator.openArticleEdit()` 与 `navigator.openArticleEdit(articleId: ...)`）。

参数声明示例（game / admin）：

| 契约 | 参数 | 位置 | codec | 必填 / 默认 |
|---|---|---|---|---|
| `/search` | `keyword` | query | `StringParamCodec` | 可选 |
| `/games` | `keyword`、`cateId` | query | `StringParamCodec` | 可选 |
| `/games/:articleId` | `articleId` | path | `StringParamCodec` | 必填 |
| `/discover/topics/:topicKey` | `topicKey` | path | `StringParamCodec` | 必填 |
| `/admin/edit/:articleId` | `articleId` | path | `StringParamCodec` | 必填 |
| `/admin/statistics` | `days` | query | `IntParamCodec` | 可选，默认 `7` |

### 6.4 Navigator 的两种实现模式

```dart
// 模式 A：强类型生成路由（game 模块）
@Singleton(as: GameNavigator)
class GameNavigatorImpl implements GameNavigator {
  GameNavigatorImpl(this._router);
  final RootStackRouter _router;

  @override
  Future<void> openGameDetail(String articleId) async {
    await _router.push<void>(GameDetailRoute(articleId: articleId));
  }
}

// 模式 B：规范路径精确解析（membership / 大多数模块）
@Singleton(as: MembershipNavigator)
class MembershipNavigatorImpl implements MembershipNavigator {
  MembershipNavigatorImpl(this._router);
  final RootStackRouter _router;

  @override
  Future<void> openFavorites() => _pushPath(AppRoutePaths.meFavorites);
  Future<void> _pushPath(String path) => pushRoutePath(_router, path);
}
```

| 维度 | 模式 A（强类型 Route） | 模式 B（`pushRoutePath`） |
|---|---|---|
| 编译期安全 | 参数名/类型由生成类保证 | 路径常量字符串，写错为 no-op |
| 某端未注册页面 | 抛 `RouteError`（除非 `onFailure`） | 静默降级 |
| 与 URL 契约一致性 | 各自维护（路由表 path 与 `AppRoutePaths` 仍需一致） | 天然同源（同一个常量） |
| 移动端 Tab 根拦截 | `push` 覆写同样生效（传 `GameDetailRoute` 等非 Tab 根走 `super.push`） | `push` 覆写同样生效 |
| 代表模块 | game（`GameListRoute` / `GameDetailRoute` / `HotRankRoute` / `SearchRoute`） | membership、community、discovery、system、auth、home、admin |

两种模式在移动端都会被 `AppRouter.push` / `pushPath` 的统一拦截覆盖（§7.5），因此模块无需感知平台差异。

---

## 7. 应用装配层

### 7.1 启动引导时序

```mermaid
sequenceDiagram
    autonumber
    participant Main as main()
    participant Boot as bootstrap()
    participant GI as GetIt 容器
    participant AR as AppRouter
    participant Mods as 8 个 GxkModuleX
    participant RT as GxkRouting
    participant UI as runApp / MaterialApp.router

    Main->>Boot: bootstrap()
    Boot->>GI: isRegistered<RootStackRouter>()? → reset()
    Boot->>AR: AppRouter(modules: _registeredModules)
    Note over AR: 构造函数只保存闭包<br/>路由表 late final，尚未构建
    Boot->>GI: registerSingleton<RootStackRouter>(router)
    Boot->>GI: configureDependencies()（di.config.dart）
    GI->>Mods: 注册 GxkModuleX、XxxNavigatorImpl、Repository、Api、DB…
    Note over Mods: NavigatorImpl 构造时取 RootStackRouter<br/>拿到的是 AppRouter 单例，此时 routes 仍未求值
    Boot->>GI: get<AuthTokenStore>().restore()
    Boot->>Boot: _initLocalization()（useDeviceLocale 失败回退 zhCn）
    Boot->>RT: install(getIt, modules: _registeredModules())
    Note over RT: 取各模块 routeContributor 的 spec →<br/>建 RouteUrlRegistry / ExternalRouter /<br/>DeepLinkLauncher / DeepLinkService 并注册
    Boot-->>Main: 返回 AppRouter
    Main->>UI: runApp(ProviderScope(GxkMobileApp / GxkDesktopApp))
    UI->>AR: 首次访问 routes → _buildLayout()/_routes
    Note over AR: 此时所有 GxkModuleX 已注册，<br/>_registeredModules() 可安全读取
    Main->>Main: addPostFrameCallback → DeepLinkService.start()
```

### 7.2 阶段表

| # | 动作 | 目的 | 若顺序颠倒 |
|---|---|---|---|
| 1 | 新建 `AppRouter` | 实例化根路由，路由表延迟构建 | — |
| 2 | 注册 `RootStackRouter` | 让模块 Navigator 注入同一个路由器 | 模块注册时解析 `RootStackRouter` 会失败（GetIt 抛未注册） |
| 3 | `configureDependencies()` | 执行各微包 `MicroPackageModule.init` | 后续 `_registeredModules()` 取不到 `GxkModuleX` |
| 4 | `AuthTokenStore.restore()` | 恢复会话（影响 `SessionRouteAuthGuard.isLoggedIn`） | 冷启动深链判定登录态错误 |
| 5 | 本地化 | `context.t` 可用 | 页面首帧文案异常 |
| 6 | `GxkRouting.install(...)` | 聚合 URL 契约并注册运行时 | `DeepLinkService` 未注册，`main` 取不到 |
| 7 | `runApp` + 首帧 | 首次访问 `router.routes` 触发 `_buildLayout()` | 若在 DI 前构建路由表，`_registeredModules()` 抛未注册 |
| 8 | `postFrame → DeepLinkService.start()` | 挂载后分发冷启动链接 | Navigator 尚未挂载导致跳转丢失 |

`_registeredModules()` 在两端的差异：

| 端 | 顺序（即合并进路由表的顺序） | 数量 |
|---|---|---|
| mobile | home → game → discovery → community → membership → auth → system | 7（无 admin） |
| desktop | home → game → discovery → community → membership → auth → system → admin | 8（含 admin） |

home 排在第一位是为了保证 `/`（`initial: true`）是根初始路由。注意 DI 的 `ExternalModule` 顺序（`di.dart`）与路由合并顺序（`_registeredModules()`）是两份独立列表：前者决定注册顺序，后者决定路由顺序；两者都由引导测试覆盖（模块 id 列表、路径集合、无 admin on mobile）。

### 7.3 两端根路由：统一的嵌套 `AutoTabsRouter`

两端 `AppRouter` 同构：把一级导航项作为 Shell 路由的 children，其余路由平铺在 Shell 之后；`push` / `pushPath` 覆写拦截 Tab 根，先 `popUntilRoot()` 再 `innerRouterOf<TabsRouter>(shellRouteName)!.setActiveIndex(index)`，因此切 Tab 不产生新的 root 栈帧，二级页 push 到 root 栈覆盖外壳。差异只在 Tab 集合与外壳 UI（desktop `NavigationRail` + 顶栏，mobile `NavigationBar`）。

| 端 | Shell 页面名 | Tab 根（顺序） | 平铺二级路由 |
|---|---|---|---|
| mobile | `GxkMobileShellRoute` → `GxkMobileShellPage` | 5 个：`/`、`/discover/rank`、`/community`、`/membership/checkin`、`/me` | 27 条 |
| desktop | `GxkDesktopShellRoute` → `GxkDesktopShellPage` | 7 个：`/`、`/games`、`/discover/rank`、`/community/notes`、`/membership/checkin`、`/system/about`、`/admin` | 43 条 |

**desktop 特有约束**：`GxkDesktopShellNav.admin` 始终是最后一个 Tab 根，非管理员仅在 `NavigationRail.destinations` 中隐藏该项，因此前 6 个索引与 `tabRoutes` 恒定对齐；登出后若当前索引落在 admin 上则回到 0。外壳的 `CallbackShortcuts`（Ctrl+K / ⌘K）置于 `Focus(autofocus: true)` 的**祖先**位置，保证快捷键从焦点链冒泡命中；顶栏搜索与账号按钮经 `pushRoutePath(rootRouter, path)` 走同一分发管线。

**两端 `_buildLayout()` 共同步骤**（以 mobile 为例）：

1. `flat` = 7 模块 `routes` 合并（32 条）；
2. 建 `byPath` 索引（`route.path → AutoRoute`）；
3. 取 `GxkMobileShellNav.tabs` 的 5 个 `path`：`/`、`/discover/rank`、`/community`、`/membership/checkin`、`/me`；逐个在 `byPath` 中找源路由，找不到直接 `StateError('Mobile tab root $tabPath is not registered by any AppModule')`；
4. 为每个 Tab 根新建子 `AutoRoute(page: source.page, path: 去掉前导 '/' 的相对路径（首页为 ''）, initial: index == 0)`，记下 `source.name` 作为 `tabRouteNames`；
5. 构造 Shell 路由：`AutoRoute(path: '/', initial: true, page: PageInfo.builder('GxkMobileShellRoute', builder: (ctx, data) => GxkMobileShellPage(tabRoutes: ...)), children: 5 个 Tab 子路由)`；
6. 输出 `[shell, ...flat 中不属于任何 Tab 根的 27 条]`。

```mermaid
flowchart TB
    subgraph ROOT["RootStackRouter（mobile）根栈"]
        direction TB
        SHELL["/  initial  GxkMobileShellRoute<br/>GxkMobileShellPage(AutoTabsRouter)"]
        subgraph TABS["Shell 的 children（Tab 各自独立栈，IndexedStack 保持状态）"]
            T0["''  → HomeRoute<br/>（首页）"]
            T1["discover/rank → RankRoute<br/>（发现）"]
            T2["community → CommunityRoute<br/>（求资源）"]
            T3["membership/checkin → CheckinRoute<br/>（会员）"]
            T4["me → MeRoute<br/>（我的）"]
        end
        SEC["其余 27 条平铺路由（root 栈 push）<br/>/games/:articleId · /games/hot · /search · /games<br/>/discover/recommend · /discover/topics · /discover/topics/:topicKey · /discover/music<br/>/community/notes · /community/faq · /community/about<br/>/me/favorites · /me/downloads · /me/orders · /membership/lottery · /membership/limited-lottery<br/>/membership/activate · /membership/support<br/>/login · /register · /forgot-password · /me/profile<br/>/system/about · /system/support · /system/game-box · /settings"]
    end
    SHELL --- TABS
```

注意事项：

- Tab 子路由是**用 `source.page` 重建的 `AutoRoute`**，只保留 `page`/`path`/`initial`；当前 5 个 Tab 根页面均无可构造参数，这是该写法的前提（若将来 Tab 根需要参数，应改为保留原 `AutoRoute` 只改 path）。
- 其余 27 条平铺路由使用**原始 `AutoRoute` 对象**（含页面构造参数与 `path` 绝对路径）；根级 `AutoRoute` 的 path 以 `/` 开头在 `AutoTabsRouter` 之外是合法的 top-level 声明。
- 展平后的完整路径集合恰好 32 条，与 7 模块 32 条 spec 一一对应（引导测试 `_flattenRoutes` 验证）；desktop 同样展平为 50 条，与 8 模块 50 条 spec 一一对应。
- desktop 的 `GxkDesktopShellNav.admin` 作为唯一管理员 Tab 根在 `AppRouter` 中无条件声明（依赖 `gxk_module_admin` 在桌面端注册），可见性由外壳按 `AuthRepository.currentSession.user.isAdmin` 或 `AppRouter.isAdmin` 控制。

### 7.4 Shell 与外壳遮挡原理（双端一致）

```mermaid
flowchart LR
    subgraph STACK["Navigator root stack（自底向上）"]
        direction BT
        S1["Shell 页<br/>Scaffold(body: AutoTabsRouter,<br/>NavigationBar / NavigationRail + 顶栏)"]
        S2["二级页（如 GameDetailPage / SearchPage）<br/>自带 Scaffold，无 Shell 外壳"]
        S3["更深二级页 ..."]
        S1 --> S2 --> S3
    end
    NOTE["底栏/侧栏只属于 Shell 页的 Scaffold；<br/>二级页在 root 栈上 push 后完全覆盖 Shell →<br/>外壳自动不可见；pop 回 Shell →<br/>IndexedStack 保留原 Tab 选中与状态"]
    STACK --- NOTE
```

`GxkMobileShellPage`：

```dart
AutoTabsRouter(
  routes: tabRoutes, // [HomeRoute(), ..., MeRoute()] 由 routeName 构造
  builder: (BuildContext context, Widget child) {
    final TabsRouter tabsRouter = AutoTabsRouter.of(context);
    return Scaffold(
      body: SafeArea(top: false, bottom: false, child: child),
      bottomNavigationBar: SafeArea(
        child: NavigationBar(
          selectedIndex: tabsRouter.activeIndex,
          onDestinationSelected: tabsRouter.setActiveIndex, // 切 Tab：不 push、不进 root 栈
          destinations: GxkMobileShellNav.tabs.map(...).toList(),
        ),
      ),
    );
  },
)
```

`GxkDesktopShellPage` 结构相同，仅把 `bottomNavigationBar: NavigationBar` 换成常驻左侧 `NavigationRail` + 顶栏，`selectedIndex: tabsRouter.activeIndex`、`onDestinationSelected: tabsRouter.setActiveIndex`；`Child` 为当前 Tab 的内容。

| 行为 | 旧实现（已删除） | 现实现（AutoTabsRouter） |
|---|---|---|
| 切 Tab | mobile 手写 `_selectedIndex` + `setState`；desktop 手写最长前缀匹配 + `_openPath` push 页面 | `TabsRouter.setActiveIndex`，两端 root 栈长度均为 1 |
| Tab 状态保持 | 每次重建页面 | `IndexedStack` 保留各 Tab 子树 |
| 二级页盖住外壳 | mobile 按路径手动 `_isTabRootPath` 隐藏，pop 回不恢复；desktop 则一直叠在同一 root 栈上 | 二级页是 root 栈新页，天然全屏覆盖；pop 恢复 Shell 原状 |
| 快捷键 | desktop `_openPath` 自行 `matcher.match` | `CallbackShortcuts` 在 `Focus(autofocus: true)` 祖先位置，调用统一 `_openPath` → `pushRoutePath` |
| 深链打开 Tab 根（如 `gxk://me`） | 可能叠第二个 Shell | 解析为 `Shell(MeRoute)` → `push` 被拦截 → 切 Tab |

### 7.5 移动端 `push` / `pushPath` 拦截流程

```mermaid
flowchart TD
    A["调用 router.push(route) 或 router.pushPath(path)"] --> B{"入口"}
    B -- "push(PageRouteInfo route)" --> C["_tabIndexFor(route)"]
    C --> C1{"route.routeName == 'GxkMobileShellRoute'?"}
    C1 -- 是 --> C2{"initialChildren 恰好 1 个?"}
    C2 -- 是 --> C3["index = tabRouteNames.indexOf(child.routeName)"]
    C2 -- 否 --> C4["返回 -1"]
    C1 -- 否 --> C5["index = tabRouteNames.indexOf(route.routeName)"]
    C3 --> D{"index >= 0?"}
    C4 --> D
    C5 --> D
    B -- "pushPath(path)" --> P1["normalized = path.split('?').first"]
    P1 --> P2["index = tabs.indexWhere(tab.path == normalized)"]
    P2 --> D
    D -- "是（目标是 Tab 根）" --> E["_selectTab(index)"]
    D -- "否（二级页 / 其它）" --> F["super.push / super.pushPath<br/>→ root 栈 normale push，全屏覆盖 Shell"]
    E --> E1["tabsRouter = innerRouterOf<TabsRouter>('GxkMobileShellRoute')"]
    E1 --> E2{"tabsRouter == null?"}
    E2 -- 是 --> E3["返回 null（Shell 尚未挂载）"]
    E2 -- 否 --> E4{"当前 canPop()?"}
    E4 -- 是 --> E5["popUntilRoot()（关闭已打开的二级页）"]
    E4 -- 否 --> E6["tabsRouter.setActiveIndex(index)"]
    E5 --> E6
    E6 --> E7["返回 null（不返回 push 结果）"]
```

`_tabIndexFor` 的两个分支对应两种来源：

- `route.routeName == 'GxkMobileShellRoute'` 且 `initialChildren.length == 1`：auto_route 对**带子路由的路径**解析（如 `PageRouteInfo` / `pushRoutePath` 解析 `/me`）会给出「Shell 路由 + 单初始子路由」形态 → 取子路由名查 Tab 索引；
- 其余：直接按 `route.routeName` 查（如模块 Navigator 拿到 `MeRoute()`、`CheckinRoute()` 等 Tab 根）。

`pushPath` 分支在字符串层比对 `GxkMobileShellNav.tabs` 的 `path`（去 `?query` 后），覆盖「传 `/me` 或 `/discover/rank`」的情况。`/me/favorites`、`/discover/topics` 等不在此列，正常走 `super.pushPath`。

### 7.6 应用侧 deepLinkBuilder

两端 `GxkMobileApp` / `GxkDesktopApp` 的 `MaterialApp.router` 都配置：

```dart
routerConfig: router.config(
  deepLinkBuilder: (PlatformDeepLink deepLink) {
    debugPrint('OS deep link intercepted: ${deepLink.uri}');
    return DeepLink.defaultPath; // 始终回首页，OS 链接交给 DeepLinkService
  },
),
```

原因：让 auto_route 不消费平台链接，避免（1）路由表/DI 未就绪时的白屏或异常；（2）绕过 `RouteMetadata` 守卫；（3）与 `DeepLinkService` 重复分发。代价是平台配置里必须关闭 Flutter 默认深链（Android `flutter_deeplinking_enabled=false`、iOS/macOS `FlutterDeepLinkingEnabled=false`），平台接入细节见 `05-routing-optimization.md` §6。

---

## 8. 端到端流程时序

### 8.1 冷启动 + OS 深链（已登录，普通页面）

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant OS as Android/iOS/macOS/Windows/Linux
    participant App as main()
    participant Boot as bootstrap()
    participant GI as GetIt
    participant DS as DeepLinkService
    participant L as ExternalDeepLinkLauncher
    participant ER as ExternalRouter
    participant REG as RouteUrlRegistry
    participant G as SessionRouteAuthGuard
    participant INV as RouteInvoker
    participant NAV as GameNavigatorImpl
    participant R as AppRouter

    U->>OS: 点击 gxk://games/93ouaatos4c0?fromSearch=true
    OS->>App: 启动应用并投递 URI
    App->>Boot: bootstrap()
    Boot->>GI: 注册 AppRouter、模块、Repository…
    Boot->>GI: GxkRouting.install（注册 DS/ER/REG/Launcher）
    Boot-->>App: AppRouter
    App->>App: runApp(...) → Shell 首帧
    App->>DS: postFrame → start()
    DS->>DS: listen(uriLinkStream) + getInitialLink()
    DS->>DS: _handleUri：raw 入 _handled 去重
    DS->>L: launch(raw, fromExternal: true)
    L->>ER: open(raw, fromExternal: true)
    ER->>ER: RouteLinkNormalizer → '/games/93ouaatos4c0?fromSearch=true'
    ER->>REG: resolve('/games/93ouaatos4c0?fromSearch=true')
    REG-->>ER: RouteMatched(spec=/games/:articleId, args{articleId:'93ouaatos4c0'})
    ER->>G: isLoggedIn? → true；isAdmin? 不需
    ER->>ER: spec.buildInvoker(locator) → INV
    ER->>INV: await invoker(args)
    INV->>NAV: openGameDetail('93ouaatos4c0')
    NAV->>R: push(GameDetailRoute(articleId))
    Note over R: push 覆写：非 Tab 根 → super.push<br/>root 栈：[Shell, GameDetailRoute]
    R-->>U: 全屏详情页（无底栏）；返回键回 Shell 原 Tab
    INV-->>ER: 完成
    ER-->>L: RouteOpened(url, spec, args)
```

补充：若链接是 `gxk://me`（Tab 根），`NodeMatched` 后 `MembershipNavigatorImpl.openMe()` → `pushRoutePath(router, '/me')` → `resolveRouteByPath` 得到 `Shell(MeRoute)` → `AppRouter.push` 命中 `_tabIndexFor` → `_selectTab(4)` → 只切到「我的」Tab，不 push 新页。

### 8.2 未登录访问需鉴权深链（`gxk://me/favorites`）

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant DS as DeepLinkService
    participant ER as ExternalRouter
    participant REG as RouteUrlRegistry
    participant G as SessionRouteAuthGuard
    participant AuthR as AuthRepository
    participant AuthN as AuthNavigatorImpl
    participant R as AppRouter

    U->>DS: OS 唤起 gxk://me/favorites
    DS->>ER: open('gxk://me/favorites', fromExternal: true)
    ER->>ER: normalize → '/me/favorites'
    ER->>REG: resolve('/me/favorites')
    REG-->>ER: RouteMatched(spec /me/favorites, requiresAuth: true)
    ER->>G: isLoggedIn?
    G->>AuthR: currentSession
    AuthR-->>G: null
    G-->>ER: false
    ER->>G: redirectToLogin(returnTo: '/me/favorites')
    G->>AuthN: openLogin()
    AuthN->>R: pushRoutePath(R, '/login') → LoginRoute
    Note over R: root 栈：[Shell, LoginRoute]<br/>登录页自带 Scaffold → 全屏，无底栏、无返回箭头到首页<br/>（页面内提供「立即注册」「忘记密码？」入口）
    G-->>ER: 完成
    ER-->>DS: RouteLoginRequired(url, returnTo: '/me/favorites')
    Note over DS: 当前仅跳转登录页；returnTo 已记录未消费（见 §12）
    U->>R: 登录成功 → AuthNavigatorImpl 关闭登录页 / 跳转个人中心
```

### 8.3 应用内主动调用（通知 / 推送载荷 / WebView 桥）

```mermaid
sequenceDiagram
    autonumber
    participant Caller as 业务代码（通知点击、推送处理、WebView 桥）
    participant L as DeepLinkLauncher（GetIt）
    participant ER as ExternalRouter
    participant REG as RouteUrlRegistry
    participant G as SessionRouteAuthGuard
    participant INV as RouteInvoker
    participant NAV as MembershipNavigatorImpl

    Caller->>L: launch('gxk://me/profile')  // fromExternal 默认 false
    L->>ER: open(url, fromExternal: false)
    ER->>ER: normalize → '/me/profile'
    ER->>REG: resolve
    REG-->>ER: RouteMatched(/me/profile, requiresAuth, externalDeepLink: false)
    Note over ER: fromExternal=false → 跳过外部链接开关拦截
    ER->>G: isLoggedIn?
    alt 已登录
        G-->>ER: true
        ER->>INV: invoker(args)
        INV->>NAV: openProfile()
        NAV->>NAV: pushRoutePath(router, '/me/profile') → ProfileRoute
        ER-->>Caller: RouteOpened
    else 未登录
        G-->>ER: false
        ER->>G: redirectToLogin(returnTo: '/me/profile')
        ER-->>Caller: RouteLoginRequired(returnTo: '/me/profile')
    end
```

调用方拿到 sealed 结果可做分支：`RouteOpened` 记成功、`RouteLoginRequired` 提示「请先登录」、`RouteOpenFailed` 按 `reason` 埋点或提示（如 `externalDisabled` / `forbidden` / `targetUnavailable`）。

### 8.4 模块内按路径导航（`pushRoutePath`）

```mermaid
sequenceDiagram
    autonumber
    participant Page as 页面（如 profile_page / admin_scaffold）
    participant NAV as XxxNavigatorImpl
    participant H as pushRoutePath (gxk_contracts)
    participant RES as resolveRouteByPath
    participant M as AppRouter.matcher
    participant R as AppRouter

    Page->>NAV: openXxx() 或 pushRoutePath(context.router, AppRoutePaths.login, replace: true)
    NAV->>H: pushRoutePath(router, path, replace?)
    H->>RES: resolveRouteByPath(router, path)
    RES->>M: match(path)（精确匹配）
    alt 命中
        M-->>RES: [RouteMatch]
        RES-->>H: PageRouteInfo.fromMatch(matches.last)
        alt replace == true
            H->>R: router.replace(route)
        else 默认
            H->>R: router.push(route)
            R->>R: _tabIndexFor：二级页 → super.push；Tab 根 → _selectTab
        end
    else 未注册（如 mobile 上的 /admin/...）
        M-->>RES: null
        RES-->>H: null
        H-->>NAV: 直接返回（no-op）
    end
```

### 8.5 Tab 切换（两种入口）

```mermaid
sequenceDiagram
    autonumber
    actor U as 用户
    participant NB as NavigationBar（Shell）
    participant TW as AutoTabsRouter / TabsRouter
    participant R as AppRouter
    participant P1 as 原 Tab 栈（如发现）
    participant P2 as 目标 Tab 栈（如我的）

    rect rgb(240, 248, 255)
    Note over U,P2: 方式一：点击底栏
    U->>NB: 点「我的」
    NB->>TW: onDestinationSelected(4) → setActiveIndex(4)
    Note over TW: root 栈不变（长度 1）；IndexedStack 切换可见子树；<br/>各 Tab 保留自己的子栈与滚动状态
    TW-->>U: 显示「我的」Tab，底栏选中 4
    end

    rect rgb(245, 255, 245)
    Note over U,P2: 方式二：代码/深链要求打开 Tab 根（push 或 pushPath 到 /me）
    U->>R: router.push(MeRoute()) 或 pushRoutePath('/me')
    R->>R: _tabIndexFor → 4
    R->>R: _selectTab(4)
    alt 当前打开了二级页（canPop）
        R->>R: popUntilRoot()
    end
    R->>TW: innerRouterOf<TabsRouter>('GxkMobileShellRoute').setActiveIndex(4)
    Note over R: 不产生第二次 push；root 栈仍为 [Shell]
    TW-->>U: 切到「我的」Tab
    end
```

### 8.6 桌面 Shell 导航项点击（Tab 模式）

```mermaid
sequenceDiagram
    actor U as 用户
    participant Rail as NavigationRail（GxkDesktopShellPage）
    participant Tabs as AutoTabsRouter / TabsRouter
    participant R as AppRouter
    participant P as 目标 Tab 页面

    U->>Rail: 点击「游戏库」（/games，index 1）
    Rail->>Tabs: tabsRouter.setActiveIndex(1)
    Tabs->>P: IndexedStack 切换到 GamesRoute 子树
    Note over R: root 栈不 push，长度保持 1；<br/>selectedIndex = tabsRouter.activeIndex
    Note over Rail: 顶栏搜索 / Ctrl+K / 账号按钮经<br/>pushRoutePath(rootRouter, path) 分发：<br/>Tab 根切 Tab，二级页 push 覆盖外壳
```

---

## 9. 平台接入层（摘要）

深链平台配置与仓库外待办（Windows 注册表、Linux `.desktop`、HTTPS App Links 服务端文件）详见 `05-routing-optimization.md` §6，此处只列与架构相关的边界：

- 平台只负责「把 URI 交给应用」；`scheme=gxk`（`gxk://host/path` 映射为 `/{host}{path}`）与 `https://(www.)gxkgame.com/...` 两种形态在 `RouteLinkNormalizer` 汇合。
- 五个平台的 Flutter 默认深链处理全部关闭或改写，统一由 `DeepLinkService` 接管（§7.6）。
- `DeepLinkService` 依赖的 `app_links` 只在 `gxk_routing` 出现；应用 `pubspec.yaml` 也声明了 `app_links` 仅用于平台工程插件接入（CocoaPods/Gradle 自动链接），业务代码不直接调用。

---

## 10. 测试与校验矩阵

| 测试目标 | 覆盖的路由原理 |
|---|---|
| `gxk_contracts/test/routing/route_contracts_test.dart`（15 例） | codec 往返与非法值、`decodeAll` 逐项解码（含值内逗号）、`RouteArgs` 类型检查、静态段优先于 `:param`、query 默认值/可选值/重复 key 无歧义解码、三类失败原因、根路径/尾斜杠/百分号编码、`buildUrl` 往返、spec 构造期校验、normalizer 四种形态、仿冒域名与不可信 scheme host 拒绝 |
| `gxk_routing/test/external_router_test.dart`（9 例） | 路径打开并传强类型参数、外部 scheme/site 链接归一化后解析、未知路径/不支持链接 `noMatch`、未登录重定向并返回 `RouteLoginRequired`、已登录打开但非管理员 `forbidden`、`externalDeepLink:false` 的外部/内部差异、invoker 抛错 → `targetUnavailable`、`DeepLinkLauncher` 委托、`CallbackRouteAuthGuard` 回调驱动守卫 |
| `gxk_routing/test/deep_link_service_test.dart`（4 例） | 冷启动链接 + 实时链接各自只处理一次、`start` 幂等与 `dispose` 停止监听、`getInitialLink` 抛错回退 `getLatestLink`、launcher 异常经 `onError` 上报且流不中断 |
| `apps/mobile/test/bootstrap_test.dart`（3 例） | 7 模块装配无 admin、32 条 spec == 展平路由路径集合、`moduleId` 集合 == `router.moduleIds`、所有 invoker 可解析（各 contributor 在 `buildInvoker` 中**立即**解析 Navigator，故此断言同时覆盖 DI 微包注册完整性）、`/games/42`、`/discover/topics/d%E5%8A%A0%E5%AF%86`、`/search?keyword=...` 解码、逐路径精确反查（`/login`→`LoginRoute`、`/me/favorites`→`FavoritesRoute`、`/games/hot`→`HotRankRoute`、`/games/42`→`GameDetailRoute`、不存在→`null`） |
| `apps/desktop/test/bootstrap_test.dart`（3 例） | 8 模块装配含 admin、50 条 spec == 展平路由树 50 条路径、`moduleId` 集合 == `router.moduleIds`、同上 invoker 与逐路径精确反查（含 Tab 根初始子路由形态） |
| `apps/mobile/test/mobile_shell_test.dart`（5 例） | 5 Tab 规范且无 admin；点 Tab 切换不改变 `router.stack` 长度；4 个二级路径 push 后 `NavigationBar` 消失、pop 恢复；二级页返回保留原 Tab；`pushPath('/me')` 与二级页上 `pushPath('/community')` 不叠第二个 Shell（`router.stack` 长度 1） |
| `apps/desktop/test/desktop_shell_test.dart`（9 例） | 6 个一级导航项；点 rail 切换不改变 `router.stack` 长度；admin 项仅管理员可见且可切换；5 个二级路径 push 后 `NavigationRail` 消失、pop 恢复；二级页返回保留原 Tab；`pushPath` 到 Tab 根不叠第二个 Shell；Ctrl+K / 顶栏搜索按钮打开 `/search`；账号菜单登录；窄窗口无 overflow |
| 8 模块 `*_navigator_impl_test.dart` | Navigator 契约实现调用到正确的路由/路径（模块自身视角） |

门禁命令（仓库根无 build_runner；生成物已在本地，CI 需先各包 `dart run build_runner build`）：

```bash
cd packages/gxk_contracts && flutter test
cd packages/gxk_routing && flutter test
cd apps/mobile && flutter test
cd apps/desktop && flutter test
flutter analyze   # 在根目录
```

---

## 11. 扩展指南（Checklist）

### 11.1 在已有模块新增一个页面

1. `presentation/pages/xxx_page.dart` 写页面（`@RoutePage()` 由 auto_route 生成）。
2. 在 `XxxModuleRouter.routes` 增加 `AutoRoute(page: XxxRoute.page, path: '/...')`，路径常量加到 `AppRoutePaths` 或模块本地 `*_route_paths.dart`。
3. 在 `XxxRouteContributor.routeSpecs` 增加对应 `RouteUrlSpec`（含 `params` 与 `metadata`）。
4. 若需要跨模块/统一入口：在模块的 `XxxNavigator` 接口（若接口在 `gxk_contracts` 的 `AppNavigators` 文件中）加方法，`XxxNavigatorImpl` 实现（强类型 Route 或 `pushRoutePath`）。
5. 该模块包内 `dart run build_runner build --delete-conflicting-outputs` 重新生成 `*.gr.dart`。
6. 跑两端 `bootstrap_test.dart`：若只加了路由没加 spec（或反之），「spec 集合 == 展平路径集合」会直接失败。
7. 若页面属于手机端 Tab 根：同步 `GxkMobileShellNav.tabs`（并确保页面无可构造参数），`mobile_shell_test` 会校验 Tab 数与路径。

### 11.2 新增一个业务模块

1. `packages/modules/gxk_module_new`：`lib/src/{gxk_module_new.dart, router/, routing/, navigation/, presentation/, di/}`；`pubspec.yaml` 只依赖 `gxk_contracts` / `gxk_core` 等基础包，不依赖其他模块。
2. `GxkModuleNew implements AppModule`，`@Singleton()`；`routeContributor => const NewRouteContributor()`。
3. `di/module_injection.dart` 写 `@InjectableInit.microPackage()`；包内 build_runner 生成 `GxkModuleNewPackageModule`。
4. 在目标应用的 `di.dart` 的 `externalPackageModulesBefore` 中加入（mobile 与 desktop 分别决定是否注册，如 admin 仅 desktop）。
5. 在目标应用的 `_registeredModules()` 中加入（放在 home 之后、顺序即合并顺序）；应用 `pubspec.yaml` 加路径依赖。
6. 在 `apps/*/test/bootstrap_test.dart` 更新模块 id 列表与路径断言（或新增用例）。

### 11.3 新增一个 URL 查询参数

1. 在 `RouteUrlSpec.params` 加 `RouteParamSpec<T>(name:, location: ParamLocation.query, codec:, isRequired?, defaultValue?)`；若值可能含 `,` 且允许多值，使用 `ListParamCodec` 并依赖 `decodeAll` 逐项解码。
2. `buildInvoker` 内用 `args.get<T>('name')`（必填/有默认值）或 `args.getOrNull<T>('name')`（可选）。
3. 对应 `Navigator` 方法与页面构造参数同步透传；`buildUrl` 会自动包含该 query。
4. 契约测试补解码/失败用例；引导测试的 `buildInvoker` 解析循环会自动覆盖新 spec。

### 11.4 新增一条外部链接形态或新域名

改 `RouteLinkNormalizer`（`scheme` 或 `webHosts`），并在 `route_contracts_test.dart` 的 normalizer 组补用例；同时注意平台工程（Android intent-filter / Info.plist / Windows / Linux）是否需要同步声明。

### 11.5 新增守卫类型

在 `RouteMetadata` 增字段 → `ExternalRouter.open` 中按顺序插入判定并返回新的 `RouteOpenFailed(reason)` 或结果类 → `RouteFailureReason` 增枚举值 → 补 `external_router_test` 分支。若需要新的会话信号，在 `RouteAuthGuard` 抽象加成员并同步 `SessionRouteAuthGuard` 与 `CallbackRouteAuthGuard`；不要在 `gxk_routing` 中直接引用业务 Repository/Navigator 类型，也不要在 `RouteInvoker` 或页面里做外部入口守卫。

---

## 12. 已知边界与演进路线

| # | 现状 | 风险/影响 | 演进建议 |
|---|---|---|---|
| 1 | `RouteLoginRequired.returnTo` 只记录不消费 | 未登录用户从深链进入、登录成功后停在登录前页而非原目标 | 登录成功处读取 `returnTo` 并 `launch(returnTo)`（`fromExternal: false`）；由 `AuthNavigator` 或会话状态监听实现 |
| 2 | `RouteInvoker` 固定 `Future<void>` | 无法拿到目标页 pop 的返回值 | 泛型化为 `Future<T?>` 并同步升级 Navigator 契约（会影响全部 50 条 spec 的 invoker 闭包） |
| 3 | `DeepLinkService` 进程内同 URL 只处理一次 | 用户重复点击同一链接不会二次跳转 | 改为带时间窗（如 2s）的去重或「相同 URL 但当前栈不在目标页时允许」策略 |
| 4 | 桌面 7 个 Tab 根与 `/games/hot`、`/games/:articleId` 等二级路径同前缀 | 若 auto_route 改为前缀匹配，二级路径可能被吞进 `/games` Tab | 当前依赖 `matcher.match` 精确匹配完整路径段；双端引导测试逐路径精确反查兜底 |
| 5 | 移动端 Tab 根以 `source.page` 重建 `AutoRoute` | Tab 根将来带构造参数会丢失 | 保留源 `AutoRoute` 仅重写 `path`/`initial`（需确认 auto_route 11 `AutoRoute` 是否提供 `copyWith` 等价能力，否则用 `RouteData` 包装） |
| 6 | `di.dart` 的 `ExternalModule` 列表与 `_registeredModules()` 是两份手写清单 | 新增模块可能只改了一处；但 `_registeredModules()` 通过 `GetIt.I<GxkModuleX>()` 取模块、且所有 `buildInvoker` 在构建期即解析 Navigator，漏注册 DI 微包会让 `bootstrap()` 直接抛错，双端引导测试可兜住 | 生成期模块清单（codegen 汇总 `MicroPackageModule`）或把模块列表收敛为一个常量源 |
| 7 | `GxkModuleX` 与多数 Navigator/Repository 为 `@Singleton` 急切注册 | 启动时构造全部 Repository/DB | 评估 `@LazySingleton` 或 `@Injectable` 按需解析（需同步调整 `_registeredModules()` 取模块的时机） |
| 8 | 外部入口 `requiresAuth` 仅对外部 URL 生效 | 应用内 `pushRoutePath('/me/favorites')` 未登录也可推入页面（由页面自行处理） | 若需统一，给 `pushRoutePath` 增加可选守卫或把个人页改为页面级重定向 |
| 9 | `memberRoutePaths.meOrders` 等少量模块私有路径未提升到 `AppRoutePaths` | 跨模块若需引用需 import 模块（违反规则） | 出现第二个消费者时提升到 `AppRoutePaths` |
| 10 | 发布侧：Windows 注册表、Linux `.desktop`、HTTPS App Links 服务端文件不在仓库内 | 安装后 `gxk://` 才能生效；`https://` 链接无法唤起 | 打包脚本/安装器补齐（见 `05` §6 与 §9） |
| 11 | 冷启动 OS 深链的**完全杀进程**实机验证尚未留档 | 单测无法复现 OS 投递与 Navigator 挂载的真实时序；`deepLinkBuilder` 与 `postFrame → DeepLinkService.start()` 已实现但缺少冷启动证据 | 按 §11.6 清单在 Android / iOS / macOS 实机逐项执行并记录结果 |

### 11.6 冷启动 Deep Link 实机验证清单（待补记录）

代码侧时序已实现：两端 `MaterialApp.router.config(deepLinkBuilder: ...)` 均返回 `DeepLink.defaultPath` 忽略 OS 链接，`main.dart` 在 `WidgetsBinding.instance.addPostFrameCallback` 中启动 `DeepLinkService`，由 `getInitialLink()` 补读冷启动 URI 并去重分发。仍需在**完全杀进程**状态逐项实机验证：

1. Android：`adb shell am force-stop <package>` 后执行 `adb shell am start -a android.intent.action.VIEW -d "gxk://games/93ouaatos4c0?fromSearch=true"`，观察是否先经过首页再进入详情、无白屏、无 `[gxk_routing] noMatch` 日志。
2. 未登录冷启动受保护深链（如 `gxk://me/favorites`）：确认进入全屏登录页且无底栏，登录后可回到目标（当前 `returnTo` 尚未消费，见 §12 #1）。
3. iOS：`xcrun simctl openurl booted "gxk://games/93ouaatos4c0?fromSearch=true"`（或真机 `simctl`/Universal Link）重复上述两组。
4. macOS：`open "gxk://games/93ouaatos4c0?fromSearch=true"` 复测冷启动（§5 已有热态/macOS 实机验证记录，冷启动结果待补）。
5. 连续两次投递同一链接，确认 `DeepLinkService` 去重不产生重复栈帧；杀进程后再次投递同一链接，确认 `_handled` 已随进程重置。

> 当前状态：第 1–5 项**未在本轮执行**（无线 Android 调试端口 `192.168.1.10:43431` 不可达），仅作为下一轮平台实机验证清单，不虚构通过结论。

---

## 附录 A：术语表

| 术语 | 含义 |
|---|---|
| 契约（Contract） | `gxk_contracts` 中的接口/值对象：`XxxNavigator`、`AppModule`、`RouteUrlSpec`、`RouteMetadata`、`ParamCodec` 等 |
| 贡献者（Contributor） | 模块内实现 `RouteContributor` 的类，返回该模块全部 `RouteUrlSpec` |
| URL 契约（Spec） | 一条「模式 + 参数声明 + invoker 构造器 + 守卫元数据」的不可变声明 |
| Invoker | `Future<void> Function(RouteArgs)`，由 `buildInvoker(locator)` 惰性生成，调用目标模块 Navigator |
| 根路由（Root Router） | 应用层 `AppRouter extends RootStackRouter`；两端均为 Shell（Tab 子路由）+ 平铺二级路由，并拦截 Tab 根 push |
| Shell | 持久外壳：桌面 `GxkDesktopShellPage`（`AutoTabsRouter` + `NavigationRail` + 顶栏），移动端 `GxkMobileShellPage`（`AutoTabsRouter` + `NavigationBar`） |
| 通路 ①/②/③ | 强类型 Route push / 规范路径 `pushRoutePath` / 外部 URL 经 `ExternalRouter` |
| 双清单校验 | 引导测试断言「URL spec 模式集合 == 合并路由树展平路径集合」 |
| 归一化（Normalize） | 把 `/path`、`gxk://...`、`https://gxkgame.com/...` 转成应用内相对路径的纯函数 |

## 附录 B：关键文件索引

| 路径 | 内容 |
|---|---|
| `packages/gxk_contracts/lib/src/routing/*.dart` | 7 个契约文件（codec/param/metadata/resolution/spec/registry/normalizer） |
| `packages/gxk_contracts/lib/src/navigation/app_route_paths.dart` | 规范路径常量 |
| `packages/gxk_contracts/lib/src/navigation/app_navigators.dart` | 8 个 Navigator 接口 |
| `packages/gxk_contracts/lib/src/navigation/route_path_resolver.dart` | `resolveRouteByPath` / `pushRoutePath` |
| `packages/gxk_contracts/lib/src/module/app_module.dart` | `AppModule` |
| `packages/gxk_routing/lib/src/gxk_routing.dart` | `GxkRouting.install` |
| `packages/gxk_routing/lib/src/external_router.dart` | `ExternalRouter` / `RouteOpenResult` / `DeepLinkLauncher` |
| `packages/gxk_contracts/lib/src/routing/route_auth_guard.dart` | `RouteAuthGuard` 守卫抽象 |
| `packages/gxk_contracts/lib/src/routing/session_route_auth_guard.dart` | `SessionRouteAuthGuard` 会话守卫默认实现 |
| `packages/gxk_routing/lib/src/route_auth_guard.dart` | `CallbackRouteAuthGuard` 回调守卫 |
| `packages/gxk_routing/lib/src/deep_link_service.dart` | `DeepLinkService` / `AppLinkSource` |
| `packages/gxk_routing/lib/src/get_it_route_service_locator.dart` | GetIt 适配 |
| `packages/modules/gxk_module_*/lib/src/router/*_module_router.dart` | 各模块路由表（8 个，共 50 条 `AutoRoute`） |
| `packages/modules/gxk_module_*/lib/src/routing/*_route_contributor.dart` | 各模块 URL 贡献（共 50 条 spec） |
| `packages/modules/gxk_module_*/lib/src/navigation/*_navigator_impl.dart` | 各模块 Navigator 实现 |
| `apps/mobile/lib/bootstrap/bootstrap.dart`、`apps/desktop/lib/bootstrap/bootstrap.dart` | 两端引导与 `_registeredModules()` |
| `apps/mobile/lib/app/app_router.dart`、`apps/desktop/lib/app/app_router.dart` | 两端根路由 |
| `apps/mobile/lib/app/gxk_mobile_shell.dart`、`apps/mobile/lib/app/gxk_mobile_app.dart` | 移动端 Shell 与应用组件 |
| `apps/desktop/lib/app/gxk_desktop_shell.dart`、`apps/desktop/lib/app/gxk_desktop_app.dart` | 桌面外壳与应用组件 |
| `docs/05-routing-optimization.md` | 优化清单、平台配置、实机验证记录（含 §10 移动端修复） |
| `docs/02-architecture.md` §6 | 早期路由骨架与整体架构 |
