import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart' as gxk_contracts;
import './admin_navigator.dart';
import '../router/admin_route_paths.dart';
import 'package:injectable/injectable.dart';

/// [AdminNavigator] implementation backed by the app-wide [RootStackRouter].
///
/// All 16 admin pages are pushed by canonical paths through
/// [RootStackRouter.buildPageRoute], so an unregistered route (e.g. mobile)
/// degrades to a safe no-op.
@Singleton(as: AdminNavigator)
class AdminNavigatorImpl implements AdminNavigator {
  AdminNavigatorImpl(this._router);

  final RootStackRouter _router;

  @override
  Future<void> openAdminHome() => _pushPath(gxk_contracts.AppRoutePaths.admin);

  @override
  Future<void> openGames() => _pushPath(AdminRoutePaths.games);

  @override
  Future<void> openDrafts() => _pushPath(AdminRoutePaths.drafts);

  @override
  Future<void> openRecycle() => _pushPath(AdminRoutePaths.recycle);

  @override
  Future<void> openArticleEdit({String? articleId}) {
    final String? id = articleId?.trim();
    return _pushPath(id == null || id.isEmpty ? AdminRoutePaths.edit : AdminRoutePaths.editOf(id));
  }

  @override
  Future<void> openPatch() => _pushPath(AdminRoutePaths.patch);

  @override
  Future<void> openStatistics({int days = 7}) => _pushPath(AdminRoutePaths.statistics);

  @override
  Future<void> openTopics() => _pushPath(AdminRoutePaths.topics);

  @override
  Future<void> openNoteAudit() => _pushPath(AdminRoutePaths.noteAudit);

  @override
  Future<void> openActivationGenerate() => _pushPath(AdminRoutePaths.activationGenerate);

  @override
  Future<void> openActivationList() => _pushPath(AdminRoutePaths.activationList);

  @override
  Future<void> openOrders() => _pushPath(AdminRoutePaths.orders);

  @override
  Future<void> openUsers() => _pushPath(AdminRoutePaths.users);

  @override
  Future<void> openDevices() => _pushPath(AdminRoutePaths.devices);

  @override
  Future<void> openFavorites() => _pushPath(AdminRoutePaths.favorites);

  @override
  Future<void> openDownloads() => _pushPath(AdminRoutePaths.downloads);

  @override
  Future<void> openPerson() => _pushPath(AdminRoutePaths.person);

  Future<void> _pushPath(String path) async {
    final PageRouteInfo? route = _router.buildPageRoute(path);
    if (route == null) return;
    await _router.push<void>(route);
  }
}
