/// Read-only auth policy checked by [RouteUrlRegistry] consumers (e.g.
/// `ExternalRouter`) before invoking a route.
///
/// Declared in the contract layer so the routing runtime depends only on
/// routing contracts, while the concrete session-backed implementation can
/// live alongside the other application contracts.
abstract interface class RouteAuthGuard {
  bool get isLoggedIn;

  bool get isAdmin;

  Future<void> redirectToLogin({String? returnTo});
}
