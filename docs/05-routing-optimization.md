# 05 · 路由优化与平台集成（Deep Link / 全局调用 / 平台特性）

> 输入：外部方案《路由两级分发 + URL 契约 + Deep Link 接入》与当前仓库（`gxk_contracts` / `gxk_routing` / 8 个业务模块 / desktop+mobile 双端）。
> 结论：已按方案落地「契约层 → 路由运行时 → 模块贡献 → 应用装配 → 平台配置」全链路，并补齐 macOS 数据库目录等平台特性问题；`flutter analyze` 零问题，15 个测试目标共 178 个用例全绿，macOS 实机验证 `gxk://games/93ouaatos4c0?fromSearch=true` 成功进入详情页。

## 1. 现状诊断与落地边界

| 原缺口 | 本轮处理 |
|---|---|
| 装配依赖手工清单 | `AppModule` 新增 `routeContributor`；应用层用同一份 `_registeredModules()` 同时驱动「合并路由表」与「URL 注册表」 |
| DI 与路由两条清单 | **部分收敛**：路由/URL 已收敛到 `AppModule` 列表；DI 仍保留 `di.dart` 的 `@InjectableInit(externalPackageModulesBefore: ...)`，因为 injectable 3 的微包注册是编译期注解，无法由运行时列表替代（由引导测试兜底：路由表与 URL spec 全量比对） |
| 跨模块契约隐式 | 所有跨模块入口仍走 `*Navigator` 接口；URL 契约 `RouteUrlSpec` 声明在 `gxk_contracts`（纯 Dart，零 Flutter/auto_route 依赖） |
| 无深链与全局入口 | 新增 `gxk_routing`：`ExternalRouter` / `DeepLinkService` / `DeepLinkLauncher` / `RouteAuthGuard`，双端装配并完成 5 个平台配置 |
| 无装配完整性检查 | 双端 bootstrap 测试强制 `specPatterns == router.routes 路径集合`，且逐一验证 `buildInvoker(locator)` 可解析 |

## 2. 契约层（`packages/gxk_contracts/lib/src/routing/`）

| 文件 | 内容 |
|---|---|
| `param_codec.dart` | `ParamCodec<T>` + `StringParamCodec` / `IntParamCodec` / `BoolParamCodec` / `EnumParamCodec` / `ListParamCodec`；非法值抛 `FormatException` |
| `route_param_spec.dart` | `ParamLocation`（path/query）、`RouteParamSpec<T>`（isRequired/defaultValue）、`RouteArgs`（强类型 `get<T>` / `getOrNull<T>`） |
| `route_metadata.dart` | `RouteMetadata`：`moduleId` / `requiresAuth` / `requiresAdmin` / `externalDeepLink` |
| `route_resolution.dart` | `RouteResolution` sealed：`RouteMatched` / `RouteFailure(reason)`；`RouteFailureReason`：`noMatch` / `missingParam` / `paramTypeMismatch` / `targetUnavailable` / `unauthorized` / `forbidden` / `externalDisabled` |
| `route_url_spec.dart` | `RouteServiceLocator`（`get<T extends Object>()` / `isRegistered`）、`RouteInvoker`、`RouteInvokerBuilder`、`RouteUrlSpec`（构造期校验模式、`buildUrl` 反向渲染）、`RouteContributor` |
| `route_url_registry.dart` | `RouteUrlRegistry.resolve(String)`：纯函数；按「静态段数 → 段数 → 声明顺序」排序，`/games/hot` 永远优先于 `/games/:articleId`；重复 query key 以 `,` 合并给 `ListParamCodec` |
| `route_link_normalizer.dart` | `RouteLinkNormalizer.toRoutePath`：`/path`、`gxk://games/42`、`https://(www.)gxkgame.com/...` → 应用内路径；其余返回 `null` |

> `RouteInvoker` 定义为 `Future<void> Function(RouteArgs)`（当前 Navigator 接口均返回 `Future<void>`）；后续如需 pop 返回值穿透，可演变为泛型 `Future<T?>` 并同步升级 Navigator 契约。

## 3. 路由运行时（`packages/gxk_routing/`）

| 组件 | 职责 |
|---|---|
| `GetItRouteServiceLocator` | 把 GetIt 适配为 `RouteServiceLocator`，invoker 不直接依赖 GetIt |
| `RouteAuthGuard` / `SessionRouteAuthGuard` | 读取 `AuthRepository.currentSession` 判断登录/管理员；未登录经 `AuthNavigator.openLogin()` 重定向 |
| `ExternalRouter.open(url, {fromExternal})` | 归一化 → `RouteUrlRegistry.resolve` → 读取 `RouteMetadata` 守卫（外部禁入 / 登录 / 管理员）→ `spec.buildInvoker(locator)(args)`；返回 `RouteOpened` / `RouteLoginRequired` / `RouteOpenFailed(reason, detail)`，失败经 `onFailure` 上报 |
| `DeepLinkLauncher` / `ExternalDeepLinkLauncher` | 全局主动调用入口（通知、推送、WebView 桥接等统一走它，与系统深链共享同一解析与守卫链路） |
| `AppLinkSource` / `AppLinksSource` | `app_links` 适配层，便于测试替换 |
| `DeepLinkService` | `start()` 订阅 `uriLinkStream` 并读取冷启动链接（失败回退 `getLatestLink`）；同一 URL 在本进程只分发一次；`dispose()` 取消订阅 |
| `GxkRouting.install(getIt, modules)` | 一次装配：聚合所有 `AppModule.routeContributor.routeSpecs` → 注册 `RouteUrlRegistry` / `ExternalRouter` / `DeepLinkLauncher` / `DeepLinkService`（不自动 start） |

## 4. 模块贡献与 URL 映射（共 50 条 spec；mobile 32 条，desktop 50 条）

| 模块 | 模式 | 目标 Navigator 方法 | 守卫 |
|---|---|---|---|
| home | `/` | `HomeNavigator.toHome`（本轮新增） | — |
| game | `/search?keyword`、`/games?keyword&cateId`、`/games/hot`、`/games/:articleId` | `openSearch` / `openGameList` / `openHotRank` / `openGameDetail` | — |
| discovery | `/discover`、`/discover/rank`、`/discover/recommend`、`/discover/topics`、`/discover/topics/:topicKey`、`/discover/music` | `openDiscover`（新增）/ `openRank` / `openRecommend` / `openTopics` / `openTopic` / `openMusic` | — |
| community | `/community`、`/community/notes`、`/community/faq`、`/community/about` | `openCommunity`（新增）/ `openNotes` / `openFaq` / `openAbout` | — |
| membership | `/me`、`/me/favorites`、`/me/downloads`、`/me/orders`、`/membership/{checkin,lottery,limited-lottery,activate,support}` | `openMe`（新增）/ `openFavorites` / `openDownloads` / `openOrders` / `openCheckin` / `openLottery` / `openLimitedLottery` / `openActivate` / `openSupport` | 除 `/me` 外均 `requiresAuth` |
| auth | `/login`、`/register`、`/forgot-password`、`/me/profile` | `openLogin` / `openRegister` / `openForgotPassword` / `openProfile` | `/me/profile`：`requiresAuth` 且禁止外部深链 |
| system | `/system/about`、`/system/support`、`/system/game-box`、`/settings` | `openAbout` / `openSupport` / `openGameBox` / `openSettings` | — |
| admin（desktop-only） | `/admin`、`/admin/{games,drafts,recycle,edit,patch,statistics,topics,note-audit,activation,activation/list,orders,users,devices,favorites,downloads,person}`、`/admin/edit/:articleId`、`/admin/statistics?days` | 18 个 `AdminNavigator` 方法 | 全部 `requiresAuth + requiresAdmin`，且 `externalDeepLink: false` |

- 每个模块新增 `lib/src/routing/<module>_route_contributor.dart` 与 Navigator 入口；`GxkModuleX.routeContributor` 暴露给应用层。
- `RouteUrlSpec` 的路径参数只放标识符（`articleId`、`topicKey`），查询参数放筛选/来源标记；布尔统一 `true/false`。
- 双端 `bootstrap_test.dart` 强制 spec 模式集合与合并后的路由表完全一致，新增页面若忘记补 spec 会直接测试失败。

## 5. 应用装配与启动时序（desktop / mobile）

1. `bootstrap()`：注册 `RootStackRouter` → `configureDependencies()` → `AuthTokenStore.restore()` → 本地化 → `GxkRouting.install(getIt, modules: _registeredModules())`。
2. `main()`：`runApp(...)` 后通过 `addPostFrameCallback` 调用 `GetIt.I<DeepLinkService>().start()`，确保 Navigator 已挂载再分发链接（冷启动链接此时由 `getInitialLink` 补发）。
3. `MaterialApp.router` 的 `router.config(deepLinkBuilder: ...)` 忽略 auto_route 自带的 OS 链接解析并固定返回 `DeepLink.defaultPath`（`/`），避免未注册路由导致白屏/重复跳转；全部外部链接统一交给 `DeepLinkService → ExternalRouter`。
4. mobile shell 的「求资源」Tab 改用 `AppRoutePaths.community` 常量（删除本地重复常量）。

## 6. 平台 Deep Link 配置

| 平台 | 配置 | 文件 |
|---|---|---|
| Android | 关闭 Flutter 默认深链 `flutter_deeplinking_enabled=false`；`VIEW/DEFAULT/BROWSABLE` intent-filter，`scheme=gxk` | `apps/mobile/android/app/src/main/AndroidManifest.xml` |
| iOS | `CFBundleURLTypes` 注册 `gxk`（`CFBundleURLName=com.gxkgame.gxkMobile`）；`FlutterDeepLinkingEnabled=false` | `apps/mobile/ios/Runner/Info.plist` |
| macOS | `CFBundleURLTypes` 注册 `gxk`（`com.gxkgame.gxkDesktop`）；`FlutterDeepLinkingEnabled=false` | `apps/desktop/macos/Runner/Info.plist` |
| Windows | 入口引入 `app_links` C API，启动时 `SendAppLinkToInstance()` 将 URI 转发给已运行实例 | `apps/desktop/windows/runner/main.cpp` |
| Linux | `GApplication` 改为 `G_APPLICATION_HANDLES_COMMAND_LINE | G_APPLICATION_HANDLES_OPEN`，`local_command_line` 返回 `FALSE` 让 `app_links_linux` 收到 command-line 信号 | `apps/desktop/linux/runner/my_application.cc` |

链接形态：

```
gxk://games/93ouaatos4c0?fromSearch=true   → /games/93ouaatos4c0?fromSearch=true
gxk://me/favorites                          → /me/favorites（未登录先跳登录）
https://gxkgame.com/discover/topics/d加密    → /discover/topics/d%E5%8A%A0%E5%AF%86
```

**发布/安装补充（仓库外）**：Windows 安装器需写入 `HKCU\Software\Classes\gxk`（`URL Protocol` + `shell\open\command`）；Linux 桌面包需 `.desktop` 声明 `MimeType=x-scheme-handler/gxk;` 并执行 `update-desktop-database`；HTTPS Universal Link / App Link 需服务端配置 `apple-app-site-association` / `assetlinks.json`（当前仅开放 `gxk://` 自定义 scheme）。

## 7. 平台特性修复：数据库目录（macOS 权限弹窗）

- **问题**：`drift_flutter.driftDatabase` 默认使用 `getApplicationDocumentsDirectory`，在 macOS 落到 `~/Documents`，首次写入会弹系统「访问文稿文件夹」授权框，且缓存库暴露在用户文稿目录。
- **修复**：`GxkDatabaseModule.gxkDatabase` 传入 `DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory)`（`gxk_database` 显式依赖 `path_provider ^2.1.7`）。
- **结果**：数据库落到 `~/Library/Application Support/com.gxkgame.gxkDesktop/gxk_game.sqlite`；重新构建并 `open gxk://...` 实机验证无任何系统授权弹窗，详情页正常加载（含缓存写入触发）。

## 8. 测试与验证

| 测试目标 | 结果 |
|---|---|
| `gxk_contracts` 路由契约（新增 14 用例：codecs、args、registry 特异性/失败分支/往返、normalizer） | 14 passed |
| `gxk_routing`（新增 12 用例：ExternalRouter 成功/外部链接/失败分支/登录守卫/管理员/外部禁入/invoker 异常/launcher；DeepLinkService 冷启动去重、幂等/释放、initial 失败回退、launcher 异常隔离） | 12 passed |
| 应用引导测试（desktop 8 / mobile 5，新增 URL spec ↔ 路由表全量一致性 + invoker 可解析 + 真实 URL 解析） | 全绿 |
| 其余基础包与 8 个模块测试 | 全绿 |
| `flutter analyze` | No issues found |
| `flutter build macos --debug` | 成功（CocoaPods 自动接入 `app_links`） |
| 实机联调 | `open gxk://games/93ouaatos4c0?fromSearch=true` → 自动进入「黑神话：悟空 v1.0.21 【136GB】」详情页；无权限弹窗 |

> 说明：应用引导测试为无头环境模拟了 `plugins.flutter.io/path_provider` 通道返回临时目录；同一测试文件内两次 `bootstrap()` 会触发 drift 多实例 debug 警告（仅测试环境噪声，不影响通过）。

## 9. 后续建议

1. **发布配置**：补 Windows 注册表脚本、Linux `.desktop` 文件与 HTTPS App Link/Universal Link 的服务端校验文件。
2. **登录回跳**：`RouteLoginRequired.returnTo` 已记录目标路径，登录成功后可自动重放该链接（当前仅跳转登录页）。
3. **返回结果穿透**：如业务需要 `push` 返回值，再把 `RouteInvoker` 泛型化为 `Future<T?>` 并同步调整 Navigator 契约。
4. **深链去重策略**：当前同 URL 进程内只处理一次；若需允许用户重复点击同一链接，可改为带时间窗的去重。
5. **装配收敛继续推进**：评估去掉 `GxkModuleX` 的 `@Singleton` 急切构造（减少启动时初始化全部 Repository/DB），或引入编译期模块清单生成以替代 `di.dart` 手写 `ExternalModule` 列表。
