import 'route_metadata.dart';
import 'route_param_spec.dart';

/// Resolves typed services for invokers without exposing the DI container.
///
/// Implemented at the app layer (GetIt adapter); the contract layer never
/// imports GetIt, auto_route or Flutter.
abstract interface class RouteServiceLocator {
  T get<T extends Object>();

  bool isRegistered<T extends Object>();
}

/// Navigates to the target described by [RouteArgs]. Implementations call a
/// module Navigator contract — never construct pages directly.
typedef RouteInvoker = Future<void> Function(RouteArgs args);

/// Builds an invoker bound to concrete services resolved from [locator].
typedef RouteInvokerBuilder = RouteInvoker Function(RouteServiceLocator locator);

/// URL contract a module contributes for one navigable screen.
final class RouteUrlSpec {
  RouteUrlSpec({
    required this.pattern,
    required this.buildInvoker,
    required this.metadata,
    List<RouteParamSpec<dynamic>> params = const <RouteParamSpec<dynamic>>[],
  }) : params = List<RouteParamSpec<dynamic>>.unmodifiable(params) {
    _validatePattern();
  }

  /// Path pattern, e.g. `/games/:articleId`. Static segments and `:name`
  /// placeholders only; query parameters are declared through [params].
  final String pattern;

  final List<RouteParamSpec<dynamic>> params;
  final RouteInvokerBuilder buildInvoker;
  final RouteMetadata metadata;

  /// Pattern split into non-empty segments.
  List<String> get patternSegments =>
      pattern.split('/').where((String segment) => segment.isNotEmpty).toList(growable: false);

  /// Number of non-placeholder segments — higher means more specific.
  int get staticSegmentCount =>
      patternSegments.where((String segment) => !segment.startsWith(':')).length;

  int get segmentCount => patternSegments.length;

  RouteParamSpec<dynamic>? paramNamed(String name) {
    for (final RouteParamSpec<dynamic> param in params) {
      if (param.name == name) return param;
    }
    return null;
  }

  /// Renders [args] back into a canonical URL (path + query). Used by
  /// round-trip tests and share-link generation.
  String buildUrl(RouteArgs args) {
    final List<String> segments = <String>[];
    for (final String segment in patternSegments) {
      if (segment.startsWith(':')) {
        final String name = segment.substring(1);
        final RouteParamSpec<dynamic>? param = paramNamed(name);
        final Object? value = args.has(name) ? args.toMap()[name] : param?.defaultValue;
        if (param == null || value == null) {
          throw StateError('Missing value for path parameter "$name"');
        }
        segments.add(Uri.encodeComponent(param.encode(value)));
      } else {
        segments.add(segment);
      }
    }
    final String path = '/${segments.join('/')}';
    final List<String> query = <String>[];
    for (final RouteParamSpec<dynamic> param in params) {
      if (param.location != ParamLocation.query) continue;
      final Object? value = args.has(param.name) ? args.toMap()[param.name] : param.defaultValue;
      if (value == null) continue;
      query.add('${param.name}=${Uri.encodeComponent(param.encode(value))}');
    }
    return query.isEmpty ? path : '$path?${query.join('&')}';
  }

  void _validatePattern() {
    if (!pattern.startsWith('/')) {
      throw ArgumentError.value(pattern, 'pattern', 'must start with "/"');
    }
    final Set<String> seen = <String>{};
    for (final RouteParamSpec<dynamic> param in params) {
      if (!seen.add(param.name)) {
        throw ArgumentError('Duplicate route parameter "${param.name}" in $pattern');
      }
    }
    for (final String segment in patternSegments) {
      if (!segment.startsWith(':')) continue;
      if (segment.length < 2) {
        throw ArgumentError('Empty path parameter in $pattern');
      }
      final String name = segment.substring(1);
      final RouteParamSpec<dynamic>? param = paramNamed(name);
      if (param == null || param.location != ParamLocation.path) {
        throw ArgumentError('Path placeholder ":$name" needs a path RouteParamSpec in $pattern');
      }
      if (!param.isRequired) {
        throw ArgumentError('Path parameter "$name" in $pattern must be required');
      }
    }
    for (final RouteParamSpec<dynamic> param in params) {
      if (param.location == ParamLocation.path && !patternSegments.contains(':${param.name}')) {
        throw ArgumentError('Path parameter "${param.name}" is not present in $pattern');
      }
    }
  }
}

/// Module-contributed collection of URL specs. The app layer aggregates every
/// contributor into one [RouteUrlRegistry].
abstract interface class RouteContributor {
  List<RouteUrlSpec> get routeSpecs;
}
