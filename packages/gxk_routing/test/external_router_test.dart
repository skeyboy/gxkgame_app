import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_routing/gxk_routing.dart';

class _MapLocator implements RouteServiceLocator {
  _MapLocator(this._services);

  final Map<Type, Object> _services;

  @override
  T get<T extends Object>() {
    final Object? service = _services[T];
    if (service == null) throw StateError('Service $T not registered');
    return service as T;
  }

  @override
  bool isRegistered<T extends Object>() => _services.containsKey(T);
}

class _RecordingGameNavigator implements GameNavigator {
  final List<String> calls = <String>[];

  @override
  Future<void> openGameDetail(String articleId) async => calls.add('detail:$articleId');

  @override
  Future<void> openGameList({String? keyword, String? categoryId}) async => calls.add('list');

  @override
  Future<void> openHotRank() async => calls.add('hot');

  @override
  Future<void> openSearch({String? keyword}) async => calls.add('search');
}

class _FakeAuthGuard implements RouteAuthGuard {
  @override
  bool isLoggedIn = false;

  @override
  bool isAdmin = false;

  int redirects = 0;
  String? lastReturnTo;

  @override
  Future<void> redirectToLogin({String? returnTo}) async {
    redirects++;
    lastReturnTo = returnTo;
  }
}

RouteUrlSpec _spec({
  required String pattern,
  required RouteInvoker Function(RouteServiceLocator locator) build,
  List<RouteParamSpec<dynamic>> params = const <RouteParamSpec<dynamic>>[],
  RouteMetadata metadata = const RouteMetadata(moduleId: 'test'),
}) {
  return RouteUrlSpec(
    pattern: pattern,
    params: params,
    metadata: metadata,
    buildInvoker: (RouteServiceLocator locator) => build(locator),
  );
}

void main() {
  late _RecordingGameNavigator gameNavigator;
  late _MapLocator locator;
  late _FakeAuthGuard guard;
  late List<RouteOpenFailed> failures;
  late ExternalRouter router;

  setUp(() {
    gameNavigator = _RecordingGameNavigator();
    locator = _MapLocator(<Type, Object>{GameNavigator: gameNavigator});
    guard = _FakeAuthGuard();
    failures = <RouteOpenFailed>[];
    router = ExternalRouter(
      registry: RouteUrlRegistry(<RouteUrlSpec>[
        _spec(
          pattern: '/games/:articleId',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'articleId',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
            RouteParamSpec<bool>(
              name: 'fromSearch',
              location: ParamLocation.query,
              codec: const BoolParamCodec(),
              defaultValue: false,
            ),
          ],
          build: (RouteServiceLocator l) {
            final GameNavigator nav = l.get<GameNavigator>();
            return (RouteArgs args) => nav.openGameDetail(args.get<String>('articleId'));
          },
        ),
        _spec(
          pattern: '/me/favorites',
          build: (RouteServiceLocator l) => (RouteArgs args) async {},
          metadata: const RouteMetadata(moduleId: 'membership', requiresAuth: true),
        ),
        _spec(
          pattern: '/admin',
          build: (RouteServiceLocator l) => (RouteArgs args) async {},
          metadata: const RouteMetadata(
            moduleId: 'admin',
            requiresAuth: true,
            requiresAdmin: true,
            externalDeepLink: false,
          ),
        ),
        _spec(
          pattern: '/boom',
          build: (RouteServiceLocator l) =>
              (RouteArgs args) => Future<void>.error(StateError('page not registered')),
        ),
      ]),
      locator: locator,
      authGuard: guard,
      onFailure: failures.add,
    );
  });

  test('opens an in-app path and passes typed args to the navigator', () async {
    final RouteOpenResult result = await router.open('/games/42?fromSearch=true');

    expect(result, isA<RouteOpened>());
    final RouteOpened opened = result as RouteOpened;
    expect(opened.spec.pattern, '/games/:articleId');
    expect(opened.args.get<String>('articleId'), '42');
    expect(opened.args.get<bool>('fromSearch'), isTrue);
    expect(gameNavigator.calls, <String>['detail:42']);
    expect(failures, isEmpty);
  });

  test('normalizes external scheme and site links before resolving', () async {
    final RouteOpenResult appLink = await router.open('gxk://games/7', fromExternal: true);
    expect(appLink, isA<RouteOpened>());
    expect(gameNavigator.calls, <String>['detail:7']);

    final RouteOpenResult siteLink = await router.open(
      'https://gxkgame.com/games/9?fromSearch=1',
      fromExternal: true,
    );
    expect(siteLink, isA<RouteOpened>());
    expect(gameNavigator.calls, <String>['detail:7', 'detail:9']);
  });

  test('reports noMatch for unknown paths and unsupported links', () async {
    final RouteOpenResult unknown = await router.open('/nope');
    expect(unknown, isA<RouteOpenFailed>());
    expect((unknown as RouteOpenFailed).reason, RouteFailureReason.noMatch);

    final RouteOpenResult foreign = await router.open('https://evil.example.com/games/1');
    expect((foreign as RouteOpenFailed).reason, RouteFailureReason.noMatch);

    final RouteOpenResult badParam = await router.open('/games/1?fromSearch=maybe');
    expect((badParam as RouteOpenFailed).reason, RouteFailureReason.paramTypeMismatch);

    expect(failures.length, 3);
    expect(gameNavigator.calls, isEmpty);
  });

  test('auth-required route redirects to login when signed out', () async {
    final RouteOpenResult result = await router.open('/me/favorites');

    expect(result, isA<RouteLoginRequired>());
    expect((result as RouteLoginRequired).returnTo, '/me/favorites');
    expect(guard.redirects, 1);
    expect(guard.lastReturnTo, '/me/favorites');
    expect(failures, isEmpty);
  });

  test('auth-required route opens when signed in and forbids non-admin', () async {
    guard.isLoggedIn = true;

    final RouteOpenResult favorites = await router.open('/me/favorites');
    expect(favorites, isA<RouteOpened>());

    final RouteOpenResult adminDenied = await router.open('/admin');
    expect(adminDenied, isA<RouteOpenFailed>());
    expect((adminDenied as RouteOpenFailed).reason, RouteFailureReason.forbidden);

    guard.isAdmin = true;
    final RouteOpenResult adminAllowed = await router.open('/admin');
    expect(adminAllowed, isA<RouteOpened>());
  });

  test('external links respect externalDeepLink metadata', () async {
    guard.isLoggedIn = true;
    guard.isAdmin = true;

    final RouteOpenResult external = await router.open('gxk://admin', fromExternal: true);
    expect(external, isA<RouteOpenFailed>());
    expect((external as RouteOpenFailed).reason, RouteFailureReason.externalDisabled);
    expect(failures.single.reason, RouteFailureReason.externalDisabled);

    final RouteOpenResult internal = await router.open('/admin');
    expect(internal, isA<RouteOpened>());
  });

  test('invoker failures surface as targetUnavailable', () async {
    final RouteOpenResult result = await router.open('/boom');

    expect(result, isA<RouteOpenFailed>());
    expect((result as RouteOpenFailed).reason, RouteFailureReason.targetUnavailable);
    expect(result.detail, contains('page not registered'));
    expect(failures.single.reason, RouteFailureReason.targetUnavailable);
  });

  test('deep link launcher delegates to the external router', () async {
    final ExternalDeepLinkLauncher launcher = ExternalDeepLinkLauncher(router);
    final RouteOpenResult result = await launcher.launch('gxk://games/5', fromExternal: true);
    expect(result, isA<RouteOpened>());
    expect(gameNavigator.calls, <String>['detail:5']);
  });

  test('CallbackRouteAuthGuard drives guards without business contract types', () async {
    bool loggedIn = false;
    bool admin = false;
    String? redirectedTo;
    final ExternalRouter callbackRouter = ExternalRouter(
      registry: RouteUrlRegistry(<RouteUrlSpec>[
        _spec(
          pattern: '/me/favorites',
          build: (RouteServiceLocator l) => (RouteArgs args) async {},
          metadata: const RouteMetadata(moduleId: 'membership', requiresAuth: true),
        ),
        _spec(
          pattern: '/admin',
          build: (RouteServiceLocator l) => (RouteArgs args) async {},
          metadata: const RouteMetadata(
            moduleId: 'admin',
            requiresAuth: true,
            requiresAdmin: true,
          ),
        ),
      ]),
      locator: locator,
      authGuard: CallbackRouteAuthGuard(
        isLoggedIn: () => loggedIn,
        isAdmin: () => admin,
        redirectToLogin: ({String? returnTo}) async {
          redirectedTo = returnTo;
        },
      ),
    );

    final RouteOpenResult loginRequired = await callbackRouter.open('/me/favorites');
    expect(loginRequired, isA<RouteLoginRequired>());
    expect(redirectedTo, '/me/favorites');

    loggedIn = true;
    final RouteOpenResult forbidden = await callbackRouter.open('/admin');
    expect(forbidden, isA<RouteOpenFailed>());
    expect((forbidden as RouteOpenFailed).reason, RouteFailureReason.forbidden);

    admin = true;
    expect(await callbackRouter.open('/admin'), isA<RouteOpened>());
  });
}
