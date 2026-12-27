import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:injectable/injectable.dart';

/// [CommunityNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// Navigates by canonical paths ([AppRoutePaths]) through
/// [RootStackRouter.buildPageRoute] so an unregistered route degrades to a
/// no-op instead of throwing.
@Singleton(as: CommunityNavigator)
class CommunityNavigatorImpl implements CommunityNavigator {
  CommunityNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openCommunity() => _pushPath('/community');

  @override
  Future<void> openNotes() => _pushPath(AppRoutePaths.communityNotes);

  @override
  Future<void> openFaq() => _pushPath(AppRoutePaths.communityFaq);

  @override
  Future<void> openAbout() => _pushPath(AppRoutePaths.communityAbout);

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
