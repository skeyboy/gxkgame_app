import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../presentation/pages/admin_activation_generate_page.dart';
import '../presentation/pages/admin_activation_list_page.dart';
import '../presentation/pages/admin_article_edit_page.dart';
import '../presentation/pages/admin_device_list_page.dart';
import '../presentation/pages/admin_down_list_page.dart';
import '../presentation/pages/admin_drafts_page.dart';
import '../presentation/pages/admin_fav_list_page.dart';
import '../presentation/pages/admin_games_page.dart';
import '../presentation/pages/admin_note_audit_page.dart';
import '../presentation/pages/admin_paid_list_page.dart';
import '../presentation/pages/admin_patch_page.dart';
import '../presentation/pages/admin_person_page.dart';
import '../presentation/pages/admin_recycle_page.dart';
import '../presentation/pages/admin_shell_page.dart';
import '../presentation/pages/admin_statistics_page.dart';
import '../presentation/pages/admin_topic_manage_page.dart';
import '../presentation/pages/admin_user_list_page.dart';
import './admin_route_paths.dart';

part 'admin_module_router.gr.dart';

/// Module-local router for the 16 desktop administration pages.
///
/// Merged into the desktop app root router through [AppModule.routes]; mobile
/// never registers this module.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AdminModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: AdminShellRoute.page, path: AppRoutePaths.admin),
    AutoRoute(page: AdminGamesRoute.page, path: AdminRoutePaths.games),
    AutoRoute(page: AdminDraftsRoute.page, path: AdminRoutePaths.drafts),
    AutoRoute(page: AdminRecycleRoute.page, path: AdminRoutePaths.recycle),
    AutoRoute(page: AdminArticleEditRoute.page, path: AdminRoutePaths.edit),
    AutoRoute(page: AdminArticleIdEditRoute.page, path: AdminRoutePaths.editDetail),
    AutoRoute(page: AdminPatchRoute.page, path: AdminRoutePaths.patch),
    AutoRoute(page: AdminStatisticsRoute.page, path: AdminRoutePaths.statistics),
    AutoRoute(page: AdminTopicManageRoute.page, path: AdminRoutePaths.topics),
    AutoRoute(page: AdminNoteAuditRoute.page, path: AdminRoutePaths.noteAudit),
    AutoRoute(page: AdminActivationGenerateRoute.page, path: AdminRoutePaths.activationGenerate),
    AutoRoute(page: AdminActivationListRoute.page, path: AdminRoutePaths.activationList),
    AutoRoute(page: AdminPaidListRoute.page, path: AdminRoutePaths.orders),
    AutoRoute(page: AdminUserListRoute.page, path: AdminRoutePaths.users),
    AutoRoute(page: AdminDeviceListRoute.page, path: AdminRoutePaths.devices),
    AutoRoute(page: AdminFavListRoute.page, path: AdminRoutePaths.favorites),
    AutoRoute(page: AdminDownListRoute.page, path: AdminRoutePaths.downloads),
    AutoRoute(page: AdminPersonRoute.page, path: AdminRoutePaths.person),
  ];
}
