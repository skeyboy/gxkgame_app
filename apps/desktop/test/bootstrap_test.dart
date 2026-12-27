import 'dart:io';

import 'package:flutter/services.dart' show MethodCall, MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_desktop/app/app_router.dart';
import 'package:gxk_desktop/bootstrap/bootstrap.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:gxk_routing/gxk_routing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Bootstrap eagerly constructs repositories, which opens the drift file
    // database through path_provider — provide a headless temp directory.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async => Directory.systemTemp.path,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
  });

  test('bootstrap assembles all micro-packages and merged module routes', () async {
    final AppRouter router = await bootstrap();

    expect(
      router.moduleIds,
      <String>['home', 'game', 'discovery', 'community', 'membership', 'auth', 'system', 'admin'],
    );
    final List<String> paths = router.routes.map((dynamic r) => r.path as String).toList();
    expect(
      paths,
      containsAll(<String>[
        '/',
        '/games',
        '/games/hot',
        '/games/:articleId',
        '/search',
        '/discover/rank',
        '/community/notes',
        '/membership/checkin',
        '/me',
        '/login',
        '/system/game-box',
        '/admin',
      ]),
    );

    expect(GetIt.I.isRegistered<GameRepository>(), isTrue);
    expect(GetIt.I.isRegistered<AuthRepository>(), isTrue);
    expect(GetIt.I.isRegistered<DiscoveryRepository>(), isTrue);
    expect(GetIt.I.isRegistered<CommunityRepository>(), isTrue);
    expect(GetIt.I.isRegistered<MembershipRepository>(), isTrue);
    expect(GetIt.I.isRegistered<SystemRepository>(), isTrue);
    expect(GetIt.I.isRegistered<AdminRepository>(), isTrue);
    expect(GetIt.I.isRegistered<GameNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<AuthNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<HomeNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<DiscoveryNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<CommunityNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<MembershipNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<SystemNavigator>(), isTrue);
    expect(GetIt.I.isRegistered<GameApi>(), isTrue);
    expect(GetIt.I.isRegistered<AuthApi>(), isTrue);
    expect(GetIt.I<FieldCipher>().decrypt('LgegYi8Ye4+Qw4n2nVPDHw=='), 'gxkg');
  });

  test('routing registry covers every merged route and all invokers resolve', () async {
    final AppRouter router = await bootstrap();
    final GetIt getIt = GetIt.I;
    final RouteUrlRegistry registry = getIt<RouteUrlRegistry>();

    final Set<String> routePaths =
        router.routes.map((dynamic route) => route.path as String).toSet();
    final Set<String> specPatterns = registry.specs.map((RouteUrlSpec spec) => spec.pattern).toSet();
    expect(specPatterns, routePaths);
    expect(
      registry.specs.map((RouteUrlSpec spec) => spec.metadata.moduleId).toSet(),
      router.moduleIds.toSet(),
      reason: 'every registered AppModule must contribute URL specs and vice versa',
    );

    expect(getIt.isRegistered<ExternalRouter>(), isTrue);
    expect(getIt.isRegistered<DeepLinkLauncher>(), isTrue);
    expect(getIt.isRegistered<DeepLinkService>(), isTrue);

    final RouteServiceLocator locator = GetItRouteServiceLocator(getIt);
    for (final RouteUrlSpec spec in registry.specs) {
      expect(
        () => spec.buildInvoker(locator),
        returnsNormally,
        reason: 'invoker for ${spec.metadata.moduleId}:${spec.pattern} must resolve its navigator',
      );
    }

    expect((registry.resolve('/games/42?fromSearch=true') as RouteMatched).args.get<String>('articleId'), '42');
    expect((registry.resolve('/discover/topics/d%E5%8A%A0%E5%AF%86') as RouteMatched).args.get<String>('topicKey'), 'd加密');
    expect((registry.resolve('/search?keyword=%E6%82%9F%E7%A9%BA') as RouteMatched).args.get<String>('keyword'), '悟空');
  });

  test('by-path navigation resolves the exact route instead of the home prefix', () async {
    final AppRouter router = await bootstrap();

    // Every static route path must resolve back to its own page. Before the
    // fix, buildPageRoute(includePrefixMatches: true) returned HomeRoute ('/')
    // for every path, so login redirects and module pushes all landed on home.
    for (final dynamic route in router.routes) {
      final String path = route.path as String;
      if (path.contains(':') || path == '*') continue;
      final resolved = resolveRouteByPath(router, path);
      expect(resolved, isNotNull, reason: 'path $path must resolve');
      expect(resolved!.routeName, route.name as String, reason: 'path $path');
    }

    expect(resolveRouteByPath(router, AppRoutePaths.login)?.routeName, 'LoginRoute');
    expect(resolveRouteByPath(router, AppRoutePaths.meFavorites)?.routeName, 'FavoritesRoute');
    expect(resolveRouteByPath(router, '/games/42')?.routeName, 'GameDetailRoute');
    expect(resolveRouteByPath(router, '/games/hot')?.routeName, 'HotRankRoute');
    expect(
      resolveRouteByPath(router, '/discover/topics/d%E5%8A%A0%E5%AF%86')?.routeName,
      'DiscoverTopicArticlesRoute',
    );
    expect(resolveRouteByPath(router, '/does/not/exist'), isNull);
  });
}
