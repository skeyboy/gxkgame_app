/// Static metadata describing how a module route may be entered.
///
/// Guards read this declaration only; they never inspect the target page or
/// the invoker closure. Modules declare policy, the external router enforces
/// it.
final class RouteMetadata {
  const RouteMetadata({
    required this.moduleId,
    this.requiresAuth = false,
    this.requiresAdmin = false,
    this.externalDeepLink = true,
  });

  /// Owner module id — matches `AppModule.moduleId`.
  final String moduleId;

  /// Requires a signed-in session; external router redirects to login.
  final bool requiresAuth;

  /// Requires `AuthUser.isAdmin` in addition to [requiresAuth].
  final bool requiresAdmin;

  /// Whether an OS/external deep link may open this route. Admin pages and
  /// internal-only screens opt out.
  final bool externalDeepLink;
}
