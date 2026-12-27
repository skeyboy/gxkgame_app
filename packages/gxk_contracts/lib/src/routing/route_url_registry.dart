import 'route_param_spec.dart';
import 'route_resolution.dart';
import 'route_url_spec.dart';

/// Pure URL → [RouteUrlSpec] matcher and typed parameter decoder.
///
/// [resolve] is side-effect free and order-stable: specs are sorted by static
/// specificity so `/games/hot` always wins over `/games/:articleId`, and the
/// same input yields the same resolution without any DI or Flutter binding.
final class RouteUrlRegistry {
  RouteUrlRegistry(Iterable<RouteUrlSpec> specs) : specs = List<RouteUrlSpec>.unmodifiable(_sort(specs));

  final List<RouteUrlSpec> specs;

  /// Resolves an app-relative URL (`/games/42?from=search`). External link
  /// shapes (`gxk://...`, `https://gxkgame.com/...`) must be normalized with
  /// `RouteLinkNormalizer` first.
  RouteResolution resolve(String rawUrl) {
    final String input = rawUrl.trim();
    if (input.isEmpty) {
      return const RouteFailure(RouteFailureReason.noMatch, detail: 'empty url');
    }
    final Uri? uri = Uri.tryParse(input);
    if (uri == null) {
      return RouteFailure(RouteFailureReason.noMatch, detail: input);
    }
    final List<String> pathSegments = uri.pathSegments
        .where((String segment) => segment.isNotEmpty)
        .toList(growable: false);
    final Map<String, List<String>> queryAll = uri.queryParametersAll;

    RouteFailure? firstFailure;
    for (final RouteUrlSpec spec in specs) {
      final List<String> patternSegments = spec.patternSegments;
      if (patternSegments.length != pathSegments.length) continue;
      bool shapeMatches = true;
      for (int i = 0; i < patternSegments.length; i++) {
        final String patternSegment = patternSegments[i];
        if (patternSegment.startsWith(':')) continue;
        if (patternSegment != pathSegments[i]) {
          shapeMatches = false;
          break;
        }
      }
      if (!shapeMatches) continue;

      final RouteResolution result = _decode(spec, patternSegments, pathSegments, queryAll);
      if (result is RouteMatched) return result;
      firstFailure ??= result as RouteFailure;
    }
    return firstFailure ?? RouteFailure(RouteFailureReason.noMatch, detail: input);
  }

  RouteResolution _decode(
    RouteUrlSpec spec,
    List<String> patternSegments,
    List<String> pathSegments,
    Map<String, List<String>> queryAll,
  ) {
    final Map<String, Object?> values = <String, Object?>{};
    for (final RouteParamSpec<dynamic> param in spec.params) {
      final String? raw = switch (param.location) {
        ParamLocation.path => pathSegments[patternSegments.indexOf(':${param.name}')],
        ParamLocation.query => _queryValue(queryAll[param.name]),
      };
      if (raw == null || raw.isEmpty) {
        if (param.isRequired) {
          return RouteFailure(
            RouteFailureReason.missingParam,
            detail: '${spec.pattern} missing "${param.name}"',
          );
        }
        if (param.defaultValue != null) {
          values[param.name] = param.defaultValue;
        }
        continue;
      }
      try {
        values[param.name] = param.decode(raw);
      } on FormatException catch (error) {
        return RouteFailure(
          RouteFailureReason.paramTypeMismatch,
          detail: '${param.name}: ${error.message}',
        );
      } catch (error) {
        return RouteFailure(
          RouteFailureReason.paramTypeMismatch,
          detail: '${param.name}: $error',
        );
      }
    }
    return RouteMatched(spec: spec, args: RouteArgs(values));
  }

  static String? _queryValue(List<String>? values) {
    if (values == null || values.isEmpty) return null;
    return values.length == 1 ? values.first : values.join(',');
  }

  static List<RouteUrlSpec> _sort(Iterable<RouteUrlSpec> specs) {
    final List<RouteUrlSpec> list = specs.toList();
    final Map<RouteUrlSpec, int> order = <RouteUrlSpec, int>{
      for (int i = 0; i < list.length; i++) list[i]: i,
    };
    list.sort((RouteUrlSpec a, RouteUrlSpec b) {
      final int staticDiff = b.staticSegmentCount.compareTo(a.staticSegmentCount);
      if (staticDiff != 0) return staticDiff;
      final int lengthDiff = b.segmentCount.compareTo(a.segmentCount);
      if (lengthDiff != 0) return lengthDiff;
      return order[a]!.compareTo(order[b]!);
    });
    return list;
  }
}
