import 'package:gxk_contracts/gxk_contracts.dart';

import 'route_auth_guard.dart';

/// Outcome of [ExternalRouter.open] — returned instead of swallowed so
/// callers, tests and analytics can distinguish every branch.
sealed class RouteOpenResult {
  const RouteOpenResult(this.url);

  final String url;
}

final class RouteOpened extends RouteOpenResult {
  const RouteOpened(super.url, {required this.spec, required this.args});

  final RouteUrlSpec spec;
  final RouteArgs args;

  @override
  String toString() => 'RouteOpened(${spec.pattern})';
}

final class RouteLoginRequired extends RouteOpenResult {
  const RouteLoginRequired(super.url, {this.returnTo});

  final String? returnTo;

  @override
  String toString() => 'RouteLoginRequired($returnTo)';
}

final class RouteOpenFailed extends RouteOpenResult {
  const RouteOpenFailed(super.url, {required this.reason, this.detail});

  final RouteFailureReason reason;
  final String? detail;

  @override
  String toString() =>
      'RouteOpenFailed(${reason.name}${detail == null ? '' : ': $detail'})';
}

typedef RouteFailureListener = void Function(RouteOpenFailed failure);

/// Thin dispatcher: normalize link → registry resolve → read declared guards
/// → call the invoker built from the app's service locator.
///
/// It never imports pages or feature modules; everything it knows comes from
/// the [RouteUrlSpec] list contributed by modules.
class ExternalRouter {
  ExternalRouter({
    required RouteUrlRegistry registry,
    required RouteServiceLocator locator,
    required RouteAuthGuard authGuard,
    RouteFailureListener? onFailure,
  })  : _registry = registry,
        _locator = locator,
        _authGuard = authGuard,
        _onFailure = onFailure;

  final RouteUrlRegistry _registry;
  final RouteServiceLocator _locator;
  final RouteAuthGuard _authGuard;
  final RouteFailureListener? _onFailure;

  Future<RouteOpenResult> open(String rawUrl, {bool fromExternal = false}) async {
    final String? routePath = RouteLinkNormalizer.toRoutePath(rawUrl);
    if (routePath == null) {
      return _fail(rawUrl, RouteFailureReason.noMatch, 'unsupported link shape');
    }

    final RouteResolution resolution = _registry.resolve(routePath);
    switch (resolution) {
      case RouteFailure(:final RouteFailureReason reason, :final String? detail):
        return _fail(rawUrl, reason, detail);
      case RouteMatched(:final RouteUrlSpec spec, :final RouteArgs args):
        final RouteMetadata metadata = spec.metadata;
        if (fromExternal && !metadata.externalDeepLink) {
          return _fail(
            rawUrl,
            RouteFailureReason.externalDisabled,
            'external deep link disabled for ${spec.pattern}',
          );
        }
        if (metadata.requiresAuth && !_authGuard.isLoggedIn) {
          await _authGuard.redirectToLogin(returnTo: routePath);
          return RouteLoginRequired(rawUrl, returnTo: routePath);
        }
        if (metadata.requiresAdmin && !_authGuard.isAdmin) {
          return _fail(
            rawUrl,
            RouteFailureReason.forbidden,
            'admin role required for ${spec.pattern}',
          );
        }
        try {
          final RouteInvoker invoker = spec.buildInvoker(_locator);
          await invoker(args);
          return RouteOpened(rawUrl, spec: spec, args: args);
        } catch (error) {
          return _fail(rawUrl, RouteFailureReason.targetUnavailable, '$error');
        }
    }
  }

  RouteOpenFailed _fail(String url, RouteFailureReason reason, String? detail) {
    final RouteOpenFailed failure = RouteOpenFailed(url, reason: reason, detail: detail);
    _onFailure?.call(failure);
    return failure;
  }
}

/// Single global entry point for proactive link navigation (push payloads,
/// notifications, WebView bridges). Application code calls this instead of
/// re-implementing URL parsing.
abstract interface class DeepLinkLauncher {
  Future<RouteOpenResult> launch(String url, {bool fromExternal = false});
}

final class ExternalDeepLinkLauncher implements DeepLinkLauncher {
  const ExternalDeepLinkLauncher(this._router);

  final ExternalRouter _router;

  @override
  Future<RouteOpenResult> launch(String url, {bool fromExternal = false}) =>
      _router.open(url, fromExternal: fromExternal);
}
