import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

enum _Mode { standard, premium }

RouteUrlSpec _spec(
  String pattern, {
  List<RouteParamSpec<dynamic>> params = const <RouteParamSpec<dynamic>>[],
  RouteMetadata metadata = const RouteMetadata(moduleId: 'test'),
}) {
  return RouteUrlSpec(
    pattern: pattern,
    params: params,
    metadata: metadata,
    buildInvoker: (RouteServiceLocator locator) =>
        (RouteArgs args) => Future<void>.value(),
  );
}

void main() {
  group('ParamCodec', () {
    test('string / int / bool / enum / list round-trip', () {
      expect(const StringParamCodec().decode('悟空'), '悟空');
      expect(const IntParamCodec().decode('42'), 42);
      expect(const IntParamCodec().encode(-7), '-7');
      expect(const BoolParamCodec().decode('true'), isTrue);
      expect(const BoolParamCodec().decode('0'), isFalse);
      expect(const BoolParamCodec().encode(true), 'true');
      const EnumParamCodec<_Mode> modeCodec = EnumParamCodec<_Mode>(_Mode.values);
      expect(modeCodec.decode('premium'), _Mode.premium);
      expect(modeCodec.encode(_Mode.standard), 'standard');
      const ListParamCodec<int> listCodec = ListParamCodec<int>(IntParamCodec());
      expect(listCodec.decode('1,2,3'), <int>[1, 2, 3]);
      expect(listCodec.encode(<int>[4, 5]), '4,5');
      expect(listCodec.decode(''), isEmpty);
      expect(listCodec.decodeAll(<String>['1', '2', '3']), <int>[1, 2, 3]);

      const ListParamCodec<String> stringListCodec =
          ListParamCodec<String>(StringParamCodec());
      expect(stringListCodec.decodeAll(<String>['a,b', 'c']), <String>['a,b', 'c']);
    });

    test('invalid raw values throw FormatException', () {
      expect(() => const IntParamCodec().decode('abc'), throwsFormatException);
      expect(() => const BoolParamCodec().decode('yes'), throwsFormatException);
      expect(
        () => const EnumParamCodec<_Mode>(_Mode.values).decode('gold'),
        throwsFormatException,
      );
    });
  });

  group('RouteArgs', () {
    test('typed access and errors', () {
      final RouteArgs args = RouteArgs(<String, Object?>{'id': 7, 'keyword': '悟空'});
      expect(args.get<int>('id'), 7);
      expect(args.get<String>('keyword'), '悟空');
      expect(args.has('id'), isTrue);
      expect(args.has('missing'), isFalse);
      expect(() => args.get<int>('keyword'), throwsStateError);
      expect(() => args.get<int>('missing'), throwsStateError);
      expect(args.getOrNull<String>('missing'), isNull);
    });
  });

  group('RouteUrlRegistry', () {
    late RouteUrlRegistry registry;

    setUp(() {
      registry = RouteUrlRegistry(<RouteUrlSpec>[
        _spec('/games'),
        _spec(
          '/games',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'keyword',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
            RouteParamSpec<String>(
              name: 'cateId',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
          ],
        ),
        _spec('/games/hot'),
        _spec(
          '/games/:articleId',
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
        ),
        _spec(
          '/search',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'keyword',
              location: ParamLocation.query,
              codec: const StringParamCodec(),
            ),
          ],
        ),
        _spec(
          '/discover/topics/:topicKey',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'topicKey',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
          ],
        ),
        _spec(
          '/tags',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<List<int>>(
              name: 'id',
              location: ParamLocation.query,
              codec: ListParamCodec<int>(IntParamCodec()),
            ),
          ],
        ),
        _spec(
          '/labels',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<List<String>>(
              name: 'label',
              location: ParamLocation.query,
              codec: ListParamCodec<String>(StringParamCodec()),
            ),
          ],
        ),
        _spec(
          '/page/:number',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<int>(
              name: 'number',
              location: ParamLocation.path,
              codec: const IntParamCodec(),
              isRequired: true,
            ),
          ],
        ),
        _spec('/'),
      ]);
    });

    test('static segments win over path parameters', () {
      final RouteMatched hot = registry.resolve('/games/hot') as RouteMatched;
      expect(hot.spec.pattern, '/games/hot');

      final RouteMatched detail = registry.resolve('/games/abc123') as RouteMatched;
      expect(detail.spec.pattern, '/games/:articleId');
      expect(detail.args.get<String>('articleId'), 'abc123');
    });

    test('query params, defaults and optional values', () {
      final RouteMatched matched = registry.resolve('/games/100?fromSearch=true&x=1') as RouteMatched;
      expect(matched.args.get<String>('articleId'), '100');
      expect(matched.args.get<bool>('fromSearch'), isTrue);

      final RouteMatched defaults = registry.resolve('/games/100') as RouteMatched;
      expect(defaults.args.get<bool>('fromSearch'), isFalse);

      final RouteMatched search = registry.resolve('/search?keyword=%E6%82%9F%E7%A9%BA') as RouteMatched;
      expect(search.args.get<String>('keyword'), '悟空');
      final RouteMatched emptySearch = registry.resolve('/search') as RouteMatched;
      expect(emptySearch.args.has('keyword'), isFalse);

      final RouteMatched list = registry.resolve('/search') as RouteMatched;
      expect(list.spec.pattern, '/search');
    });

    test('repeated query keys decode each occurrence without comma ambiguity', () {
      final RouteMatched matched = registry.resolve('/tags?id=1&id=2') as RouteMatched;
      expect(matched.args.get<List<int>>('id'), <int>[1, 2]);

      final RouteMatched commaValues =
          registry.resolve('/labels?label=a,b&label=c') as RouteMatched;
      expect(commaValues.args.get<List<String>>('label'), <String>['a,b', 'c']);
    });

    test('failure reasons: noMatch, missingParam, paramTypeMismatch', () {
      final RouteFailure noMatch = registry.resolve('/nope/1') as RouteFailure;
      expect(noMatch.reason, RouteFailureReason.noMatch);

      final RouteFailure empty = registry.resolve('   ') as RouteFailure;
      expect(empty.reason, RouteFailureReason.noMatch);

      final RouteFailure missing = registry.resolve('/discover/topics/') as RouteFailure;
      expect(missing.reason, RouteFailureReason.noMatch);

      final RouteFailure typeMismatch = registry.resolve('/page/not-a-number') as RouteFailure;
      expect(typeMismatch.reason, RouteFailureReason.paramTypeMismatch);
      expect(typeMismatch.detail, contains('number'));
    });

    test('root, trailing slash and percent-encoded path parameters', () {
      expect((registry.resolve('/') as RouteMatched).spec.pattern, '/');
      expect((registry.resolve('/games/') as RouteMatched).spec.pattern, '/games');
      final RouteMatched space = registry.resolve('/games/a%20b') as RouteMatched;
      expect(space.args.get<String>('articleId'), 'a b');
      final RouteMatched zh = registry.resolve('/discover/topics/d%E5%8A%A0%E5%AF%86') as RouteMatched;
      expect(zh.args.get<String>('topicKey'), 'd加密');
    });

    test('buildUrl round-trips through resolve', () {
      final RouteMatched original =
          registry.resolve('/games/42?fromSearch=true') as RouteMatched;
      final String url = original.spec.buildUrl(original.args);
      expect(url, '/games/42?fromSearch=true');
      final RouteMatched roundTrip = registry.resolve(url) as RouteMatched;
      expect(roundTrip.spec.pattern, original.spec.pattern);
      expect(roundTrip.args.get<String>('articleId'), '42');
      expect(roundTrip.args.get<bool>('fromSearch'), isTrue);
    });

    test('spec validation rejects malformed patterns', () {
      expect(
        () => RouteUrlSpec(
          pattern: 'games',
          metadata: const RouteMetadata(moduleId: 'test'),
          buildInvoker: (RouteServiceLocator locator) => (RouteArgs args) async {},
        ),
        throwsArgumentError,
      );
      expect(
        () => RouteUrlSpec(
          pattern: '/games/:id',
          metadata: const RouteMetadata(moduleId: 'test'),
          buildInvoker: (RouteServiceLocator locator) => (RouteArgs args) async {},
        ),
        throwsArgumentError,
      );
    });
  });

  group('RouteLinkNormalizer', () {
    test('relative paths are preserved', () {
      expect(RouteLinkNormalizer.toRoutePath('/games/42?from=search'), '/games/42?from=search');
      expect(RouteLinkNormalizer.toRoutePath(' /search '), '/search');
    });

    test('custom scheme maps host + path into app path', () {
      expect(RouteLinkNormalizer.toRoutePath('gxk://games/42'), '/games/42');
      expect(RouteLinkNormalizer.toRoutePath('gxk://games/42?fromSearch=true'), '/games/42?fromSearch=true');
      expect(RouteLinkNormalizer.toRoutePath('gxk://discover/topics/d%E5%8A%A0%E5%AF%86'), '/discover/topics/d%E5%8A%A0%E5%AF%86');
      expect(RouteLinkNormalizer.toRoutePath('gxk://'), '/');
      expect(RouteLinkNormalizer.toRoutePath('GXK://games'), '/games');
    });

    test('site links map to the same app path', () {
      expect(RouteLinkNormalizer.toRoutePath('https://gxkgame.com/games/42'), '/games/42');
      expect(RouteLinkNormalizer.toRoutePath('https://www.gxkgame.com/search?keyword=x'), '/search?keyword=x');
      expect(RouteLinkNormalizer.toRoutePath('https://gxkgame.com/'), '/');
    });

    test('unsupported links return null', () {
      expect(RouteLinkNormalizer.toRoutePath(''), isNull);
      expect(RouteLinkNormalizer.toRoutePath('https://evil.example.com/games/42'), isNull);
      expect(RouteLinkNormalizer.toRoutePath('https://gxkgame.com.evil.com/games/42'), isNull);
      expect(RouteLinkNormalizer.toRoutePath('https://evil.com/?next=https://gxkgame.com/games/42'), isNull);
      expect(RouteLinkNormalizer.toRoutePath('ftp://gxkgame.com/games/42'), isNull);
      expect(RouteLinkNormalizer.toRoutePath('games/42'), isNull);
    });

    test('untrusted custom-scheme host never matches a known route', () {
      final String? path = RouteLinkNormalizer.toRoutePath('gxk://evil/games/42');
      expect(path, '/evil/games/42');
      // The extra host segment is preserved as an unmatched path segment so
      // the registry rejects the link instead of routing to /games/:articleId.
      expect(RouteUrlRegistry(<RouteUrlSpec>[
        _spec(
          '/games/:articleId',
          params: <RouteParamSpec<dynamic>>[
            RouteParamSpec<String>(
              name: 'articleId',
              location: ParamLocation.path,
              codec: const StringParamCodec(),
              isRequired: true,
            ),
          ],
        ),
      ]).resolve(path!), isA<RouteFailure>());
    });
  });
}
