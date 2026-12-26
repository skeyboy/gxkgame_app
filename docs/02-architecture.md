# 工程架构方案（Flutter Pub Workspace + 模块化）

> 目标：在单一仓库内以 pub workspace 组织「共享包 + 业务模块 + 双端应用」，模块只通过**契约包**对外暴露能力，
> 应用层只做**组装**。首个里程碑先打通网络层（Retrofit + Dio）与字段加解密。

## 1. 技术栈与职责

| 关注点 | 选型 | 落点 |
|---|---|---|
| 包管理 | Dart pub workspace | 根 `pubspec.yaml` 的 `workspace:` |
| 依赖注入 | `injectable` + `get_it` | 各包 `@InjectableInit.microPackage()`，应用 `@InjectableInit` 汇总 |
| 路由 | `auto_route` | 每个业务模块自带 micro router，应用根路由合并 `module.routes` |
| 网络 | `dio` + `retrofit` | `gxk_network` |
| JSON 模型 | `freezed` + `json_serializable` | `gxk_network` DTO、`gxk_contracts` 领域模型、模块内 UI State |
| 状态管理 | `flutter_riverpod` | 模块 `presentation/state`，页面 `ConsumerWidget` |
| 国际化 | `slang` + `slang_flutter` + `slang_build_runner` | `gxk_l10n`（zh-CN / en） |
| 资源模型化 | `flutter_gen_runner` | `gxk_ui`（品牌资源）与两个 app（平台资源） |
| 数据库 | `drift` + `drift_flutter` + `sqlite3`（hooks `source: system`） | `gxk_database` |
| 加解密 | `pointycastle`（AES-256-CBC / PKCS7） | `gxk_core` 的 `FieldCipher` |

## 2. 目录结构

```text
gxkgame_app/
├── pubspec.yaml                     # workspace 根（仅声明 workspace 成员）
├── analysis_options.yaml            # 全局 lint，忽略 *.g.dart / *.freezed.dart / *.gr.dart 等
├── docs/                            # 方案与接口数据
├── packages/
│   ├── gxk_core/                    # 共享内核（纯 Dart）
│   │   └── lib/src/
│   │       ├── crypto/field_cipher.dart        # AES-256-CBC 字段加解密 + 深遍历解密
│   │       ├── crypto/field_cipher.dart        # encrypt/decrypt/deepDecrypt 全在这里
│   │       ├── auth/auth_token_store.dart      # AuthTokenStore 接口（跨层）
│   │       └── result/paged_result.dart        # PagedResult<T> / AppFailure
│   ├── gxk_contracts/               # 对外契约（领域模型 + 接口 + 路由契约）
│   │   └── lib/src/
│   │       ├── models/              # GameSummary / GameDetail / GameNote / AuthSession ...（freezed）
│   │       ├── repositories/        # GameRepository / AuthRepository 抽象
│   │       ├── navigation/          # GameNavigator / AuthNavigator + AppRoutePaths
│   │       └── module/app_module.dart          # 模块描述契约（moduleId + routes）
│   ├── gxk_network/                 # 基础设施：网络
│   │   └── lib/src/
│   │       ├── config/              # GxkApiConfig（baseUrl / 超时）
│   │       ├── client/              # Dio 工厂与拦截器（Auth / FieldDecrypt / 日志）
│   │       ├── api/                 # Retrofit：GameApi / AuthApi
│   │       ├── dto/                 # freezed 请求/响应 DTO
│   │       └── di/network_module.dart          # micro package 注册
│   ├── gxk_database/                # 基础设施：drift
│   │   └── lib/src/
│   │       ├── tables/              # cached_games / download_logs / search_histories
│   │       ├── daos/                # GameCacheDao
│   │       └── gxk_database.dart
│   ├── gxk_l10n/                    # slang 多语言（zh-CN / en）
│   ├── gxk_ui/                      # 设计系统：主题、品牌资源（flutter_gen）
│   └── modules/
│       ├── gxk_module_game/         # 游戏模块：实现 GameRepository / GameNavigator
│       ├── gxk_module_auth/         # 认证模块：实现 AuthRepository / TokenProvider / AuthNavigator
│       └── gxk_module_home/         # 首页模块：只消费契约，不依赖其他业务模块
└── apps/
    ├── desktop/                     # gxk_desktop：macOS / Windows / Linux
    └── mobile/                      # gxk_mobile：Android / iOS
```

## 3. 依赖方向（严格单向）

```text
                ┌──────────────────────────── apps/desktop · apps/mobile ───────────────────────────┐
                │                 （唯一组装层：DI 汇总、根路由合并、ProviderScope）                  │
                └───────────────┬───────────────────────┬───────────────────────┬───────────────────┘
                                │                       │                       │
                    ┌───────────▼─────────┐ ┌───────────▼─────────┐ ┌───────────▼─────────┐
                    │  gxk_module_home    │ │  gxk_module_game    │ │  gxk_module_auth    │
                    │ 只依赖 contracts    │ │ contracts+network   │ │ contracts+network   │
                    │                    │ │ +database+l10n+ui   │ │ +database+l10n+ui   │
                    └───────────┬─────────┘ └───────────┬─────────┘ └───────────┬─────────┘
                                │                       │                       │
                    ┌───────────▼───────────────────────▼───────────────────────▼─────────┐
                    │        gxk_contracts   （接口 / 领域模型 / 路由契约 / AppModule）       │
                    └───────────┬───────────────────────┬───────────────────────┬─────────┘
                                │                       │                       │
                        ┌───────▼──────┐        ┌───────▼───────┐       ┌───────▼───────┐
                        │  gxk_network │        │  gxk_database │       │    gxk_ui     │
                        └───────┬──────┘        └───────┬───────┘       └───────────────┘
                                └───────────────┬───────┘
                                        ┌───────▼───────┐      ┌────────────┐
                                        │   gxk_core    │      │  gxk_l10n  │
                                        └───────────────┘      └────────────┘
```

硬性规则：

1. **模块之间零依赖**：`home` 不 import `game` / `auth`；跨模块交互只通过 `gxk_contracts` 的接口 + DI 解析。
2. `gxk_core` 零 Flutter 依赖（纯 Dart），`gxk_contracts` 仅额外依赖 `freezed_annotation` / `auto_route`（路由契约需要 `AutoRoute` 类型）。
3. 只有应用层可以同时 import 所有模块包与生成物；模块包之间禁止相互 import。
4. 基础设施包（network / database）不感知业务模块，只被模块依赖。

## 4. 契约层（公用 module）

`gxk_contracts` 就是“把所有模块对外依赖抽取到公用 module”的落点：

| 类别 | 内容 | 示例 |
|---|---|---|
| 领域模型 | freezed 不可变模型 | `GameSummary` `GameDetail` `GameNote` `HotGame` `GameStats` `GameListQuery` `GameListResult` `AuthUser` `AuthSession` |
| 仓库接口 | 业务模块实现并注册 DI | `GameRepository`、`AuthRepository` |
| 导航接口 | 模块实现，供其他模块跨模块跳转 | `GameNavigator`、`AuthNavigator` |
| 路由路径常量 | 跨模块唯一路径来源 | `AppRoutePaths.gameList = '/games'` |
| 模块描述 | 每个模块实现，应用装配路由 | `AppModule { String get moduleId; List<AutoRoute> get routes; }` |

以 `GameRepository` 为例：

```dart
abstract interface class GameRepository {
  Future<GameListResult> fetchGames(GameListQuery query);   // 远端优先，失败回退 drift 缓存
  Future<GameDetail> fetchGameDetail(String articleId);     // 远端优先，失败回退缓存
  Future<GameStats> fetchStats();
  Future<List<GameNote>> fetchNotes({int page, int pageSize, int type});
  Future<int> fetchTodayCount();
  Future<List<GameSummary>> fetchRecentlyCached({int limit});
  Future<void> clearCache();
}
```

`gxk_module_game` 的 `GameRepositoryImpl` 标注 `@Singleton(as: GameRepository)`，消费方（页面 Provider、`home` 模块）只写 `getIt<GameRepository>()`，拿到的就是实现。

## 5. 依赖注入：injectable 微包 + 应用汇总

```text
gxk_core      @InjectableInit.microPackage()  → GxkCorePackageModule
gxk_network   @InjectableInit.microPackage()  → GxkNetworkPackageModule
gxk_database  @InjectableInit.microPackage()  → GxkDatabasePackageModule
module_*      @InjectableInit.microPackage()  → GxkModuleXxxPackageModule
                     │
apps/*  lib/bootstrap/di.dart
@InjectableInit(
  initializerName: 'init',
  externalPackageModulesBefore: [
    ExternalModule(GxkCorePackageModule),
    ExternalModule(GxkNetworkPackageModule),
    ExternalModule(GxkDatabasePackageModule),
    ExternalModule(GxkModuleHomePackageModule),
    ExternalModule(GxkModuleGamePackageModule),
    ExternalModule(GxkModuleAuthPackageModule),
  ],
)
```

- 微模块包内用 `@LazySingleton` / `@Singleton(as: 接口)` / `@injectable` 注册；生成物 `<file>.module.dart` 由包 barrel 导出。
- 应用初始化顺序：先构造延迟路由表的 `AppRouter(modules: ...)` 并注册为 `RootStackRouter` → `await configureDependencies()`（微包注册模块实现）→ `LocaleSettings.useDeviceLocale()` → `runApp`。路由实例必须先于 DI 注册，因为模块导航器在注册时即解析 `RootStackRouter`；路由表本身懒加载到首次访问，此时所有 `AppModule` 已就绪。
- 模块导航实现（如 `GameNavigatorImpl`）依赖 `RootStackRouter` 做无 Context 跳转；因注入是懒解析，不存在循环构造。
- 测试期可在 `GetIt` 上注册替身，或在 Riverpod 层用 `overrideWith` 替换仓库 Provider。

## 6. 路由：每模块 micro router，应用合并

auto_route 官方 “Micro/External Packages” 模式：

```dart
// packages/modules/gxk_module_game/lib/src/router/game_module_router.dart
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class GameModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: GameListRoute.page, path: AppRoutePaths.gameList),
    AutoRoute(page: GameDetailRoute.page, path: AppRoutePaths.gameDetail),
    AutoRoute(page: HotRankRoute.page, path: AppRoutePaths.hotRank),
  ];
}

// packages/modules/gxk_module_game/lib/src/gxk_module_game.dart
@Singleton()
class GxkModuleGame implements AppModule {
  @override
  String get moduleId => 'game';
  @override
  List<AutoRoute> get routes => GameModuleRouter().routes;
}
```

应用根路由不写任何页面：

```dart
class AppRouter extends RootStackRouter {
  AppRouter({required List<AppModule> Function() modules}) : _modules = modules;
  final List<AppModule> Function() _modules;
  late final List<AutoRoute> _routes =
      _modules().expand((AppModule module) => module.routes).toList(growable: false);
  @override
  List<AutoRoute> get routes => _routes;
}
```

| 模块 | 页面 | 路径 |
|---|---|---|
| home | `HomePage`（initial） | `/` |
| game | `GameListPage` / `GameDetailPage` / `HotRankPage` | `/games` `/games/:articleId` `/games/hot` |
| auth | `LoginPage` | `/login` |

跨模块跳转不 import 对方页面：`home` 注入 `GameNavigator` / `AuthNavigator`，实现方用生成的 `GameDetailRoute(articleId: id)` 等强类型路由。

## 7. 网络层与加解密管线（首个里程碑重点）

```text
页面 / Riverpod Provider
   │  GameRepository (contracts)
   ▼
GameRepositoryImpl (module_game)          AuthRepositoryImpl (module_auth)
   │  GameApi (retrofit)                     │  cipher.encrypt(password) → AuthApi.login
   ▼                                          ▼
Dio (GxkApiClient)
   ├─ AuthInterceptor        → 读取 AuthTokenStore.accessToken，注入 Authorization: Bearer
   ├─ FieldDecryptInterceptor→ onResponse: 对 Map/List 递归尝试 FieldCipher.decrypt
   └─ GxkErrorInterceptor      → 将 DioException 归一为 AppFailure
   ▼
https://gxkgame.com/api
```

- **加解密归属 `gxk_core.FieldCipher`**：构造时注入 `FieldCryptoSpec`（key/iv 常量来自逆向结论），`encrypt(String)` / `decrypt(String)` / `deepDecrypt(Object?)`。
- **解密在拦截器统一完成**：Retrofit DTO 拿到的已是明文，业务层与模型层不感知密文；`FieldCipher.decrypt` 的“解不开就原样返回”同时兼容明文路由。
- **请求侧**：仅密码类字段需加密，由 `AuthRepositoryImpl` 显式调用 `FieldCipher.encrypt`，不在拦截器里猜测字段。
- **错误归一**：`GxkErrorInterceptor` 把 `DioException`、`code != 0`、HTTP 401 映射为 `AppFailure`（网络/超时/未授权/业务/解析）。
- **DTO → 领域模型**：模块仓库内手写 mapper（扩展方法），DTO 不泄漏给 UI。
- **缓存策略**：`GameRepositoryImpl` 远端成功后写入 drift；远端失败回退缓存并标记 `fromCache`。

## 8. 数据库（drift）

| 表 | 主键 | 用途 |
|---|---|---|
| `cached_games` | `article_id` | 列表/详情轻量缓存（标题、分类、封面、发布日期、解压码、链接） |
| `download_logs` | 自增 `id` | 本地浏览/复制链接日志（`article_id`、`title`、`action`、`created_at`） |
| `search_histories` | 自增 `id` | 搜索关键词历史（唯一 `keyword` + `created_at`） |

`GameCacheDao` 暴露 upsert / 分页读取 / 最近浏览 / 清理；`GxkDatabase` 经 `drift_flutter.driftDatabase(name: 'gxk_game')` 创建，测试用 `NativeDatabase.memory()`。

## 9. 状态管理（Riverpod）

- 应用根 `ProviderScope`；模块内 Provider 只依赖契约接口：
  - `gameRepositoryProvider = Provider<GameRepository>((ref) => getIt<GameRepository>())`
  - `gameListProvider = FutureProvider.autoDispose.family<GameListResult, GameListQuery>(...)`
  - `gameDetailProvider = FutureProvider.autoDispose.family<GameDetail, String>(...)`
  - `hotRankProvider` / `todayCountProvider`
  - `authControllerProvider = NotifierProvider<AuthController, AuthState>`（登录态、加载、错误）
- UI 用 `ConsumerWidget` + `ref.watch(...).when(...)` 渲染 loading / error / data。

## 10. 国际化（slang）与资源（flutter_gen）

- `packages/gxk_l10n`：`lib/i18n/zh-CN.i18n.json`、`en.i18n.json`，build.yaml 配置 `slang_build_runner`，生成 `Strings`/`AppLocale`，`TranslationProvider` 由应用 root 包裹；应用根用 `TranslationProvider` 包裹 `MaterialApp.router`，页面用 `context.t` 获取随语言切换重建的翻译。
- `packages/gxk_ui`：`assets/images/brand_logo.png` → `lib/gen/assets.gen.dart`（`Assets.images.brandLogo`），并提供 `GxkTheme`（主色 `#003333`、明暗双主题）。
- `apps/desktop`、`apps/mobile`：各自持有 `assets/images/app_mark.png` 并生成 `lib/gen/assets.gen.dart`（flutter_gen 资源模型已生成，可按需用于启动页/占位图）。

## 11. 测试与验证策略

| 层 | 测试 |
|---|---|
| gxk_core | 逆向测试向量：`decrypt(密文)==明文`、`encrypt("gxkg")=="LgegYi8Ye4+Qw4n2nVPDHw=="`、`encrypt("True")=="BWEytLeADvK/qZvhssRw/Q=="`、混合 JSON 递归解密、非法输入原样返回 |
| gxk_network | 假 `HttpClientAdapter` 返回真实密文 JSON → `GameApi.fetchGameList` 得到明文 DTO；断言 `Authorization` 头；断言登录请求 `Password` 为 AES 密文 |
| gxk_database | `NativeDatabase.memory()`：upsert、分页查询、最近缓存、日志与搜索历史 |
| 模块 | 仓库映射/缓存回退/密码加密（Fake Api + 内存库）；导航合同实现可解析 |
| apps | 路由装配条数、模块 `moduleId` 唯一性等纯 Dart 装配测试 |
| 全局 | `dart run build_runner build` → `dart analyze` 零告警 → `flutter test` 全绿 |

## 12. 代码生成命令

```bash
export PATH="$HOME/fvm/versions/3.50.0/bin:$PATH"
cd packages/gxk_core       && dart run build_runner build --delete-conflicting-outputs
cd packages/gxk_contracts  && dart run build_runner build --delete-conflicting-outputs
cd packages/gxk_network    && dart run build_runner build --delete-conflicting-outputs
cd packages/gxk_database   && dart run build_runner build --delete-conflicting-outputs
cd packages/gxk_l10n       && dart run build_runner build --delete-conflicting-outputs
cd packages/gxk_ui         && dart run build_runner build --delete-conflicting-outputs
cd packages/modules/<mod>  && dart run build_runner build --delete-conflicting-outputs
cd apps/desktop            && dart run build_runner build --delete-conflicting-outputs
cd apps/mobile             && dart run build_runner build --delete-conflicting-outputs
```

## 13. 取舍与后续路线

- 本期只实现「只读」网络能力（列表、详情、榜单、留言、登录/注册/重置密码接口）；下单、积分、管理端接口在 `api-endpoints.json` 中已梳理未接入。
- 登录态先驻留内存（`InMemoryAuthTokenStore`），重启失效；后续接入安全存储（`flutter_secure_storage`）并复用 drift 记录。
- 富文本 `contents` 暂以纯文本清洗展示，未引入 WebView/HTML 渲染插件。
- 模块路由的 `AutoRoute` 在构造时创建；若需延迟加载可切 `deferredLoading`。

## 14. 实际落地与验证结果

- 代码生成：11 个 workspace 成员（6 基础包 + 3 业务模块 + 2 应用）全部执行 `build_runner`，生成 freezed / json_serializable / retrofit / injectable micro-package / auto_route / slang / drift / flutter_gen 产物。
- `flutter analyze`：No issues found（分析器排除 `*.g.dart` / `*.freezed.dart` / `*.gr.dart` / `*.module.dart` 等生成物）。
- `flutter test` / `dart test`：全绿，共 14 个用例：
  - `gxk_core` 6 项（真实密文向量、确定性加密、空串、混合 JSON 深解、三种日期格式）
  - `gxk_network` 4 项（真实抓包响应经拦截器→Retrofit DTO 全字段明文、明文路由透传、Bearer 头、401 → AppFailure）
  - `gxk_database` 2 项（内存 SQLite：摘要 upsert 不覆盖详情列、排序/搜索/日志/历史）
  - `apps/desktop` 与 `apps/mobile` 各 1 项（DI 契约装配 + 合并路由表 `['/', '/games', '/games/hot', '/games/:articleId', '/login']`）
- 平台构建：`apps/desktop` `flutter build macos --debug` 产出 `gxk_desktop.app`；`apps/mobile` `flutter build apk --debug` 产出 `app-debug.apk`。
- 本地运行 `flutter test` 时 `sqlite3` hooks 默认会从 GitHub 下载预编译动态库；在受限网络下已在根 pubspec 与各 app/database pubspec 配置 `hooks.user_defines.sqlite3.source: system` 使用系统 SQLite。打包分发时可移除该配置以随应用携带固定版本的 SQLite。
