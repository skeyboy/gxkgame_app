import 'route_param_spec.dart';
import 'route_url_spec.dart';

/// Why a URL could not be opened as an in-app route.
enum RouteFailureReason {
  /// No pattern matched, or the URL is not a supported link shape.
  noMatch,

  /// A required path/query parameter is absent or empty.
  missingParam,

  /// A raw value failed decoding through its [ParamCodec].
  paramTypeMismatch,

  /// The invoker threw — typically a navigation target is not registered.
  targetUnavailable,

  /// The route requires login and the user is signed out.
  unauthorized,

  /// The route requires an admin session.
  forbidden,

  /// External deep links are not allowed for this route.
  externalDisabled,
}

/// Result of matching a URL path against a [RouteUrlSpec].
sealed class RouteResolution {
  const RouteResolution();
}

final class RouteMatched extends RouteResolution {
  const RouteMatched({required this.spec, required this.args});

  final RouteUrlSpec spec;
  final RouteArgs args;

  @override
  String toString() => 'RouteMatched(${spec.pattern}, $args)';
}

final class RouteFailure extends RouteResolution {
  const RouteFailure(this.reason, {this.detail});

  final RouteFailureReason reason;
  final String? detail;

  @override
  String toString() => 'RouteFailure($reason${detail == null ? '' : ': $detail'})';
}
