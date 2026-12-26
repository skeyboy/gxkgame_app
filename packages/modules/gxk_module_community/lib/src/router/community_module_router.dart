import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_community/src/presentation/pages/about_page.dart';
import 'package:gxk_module_community/src/presentation/pages/community_shell_page.dart';
import 'package:gxk_module_community/src/presentation/pages/faq_page.dart';
import 'package:gxk_module_community/src/presentation/pages/notes_page.dart';

part 'community_module_router.gr.dart';

/// Local path constant for the `/community` segmented container.
///
/// `gxk_contracts` currently declares only the three leaf paths
/// ([AppRoutePaths.communityNotes], [AppRoutePaths.communityFaq],
/// [AppRoutePaths.communityAbout]); the shell path is owned by this module.
abstract final class CommunityRoutePaths {
  static const String community = '/community';
}

/// Module-local router: routes are declared next to the pages they own and
/// merged into the app root router through [AppModule.routes].
///
/// All static paths are declared shallowest-first so `/community` resolves to
/// the segmented container and `/community/notes` is not shadowed.
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class CommunityModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: CommunityShellRoute.page, path: CommunityRoutePaths.community),
    AutoRoute(page: CommunityNotesRoute.page, path: AppRoutePaths.communityNotes),
    AutoRoute(page: CommunityFaqRoute.page, path: AppRoutePaths.communityFaq),
    AutoRoute(page: CommunityAboutRoute.page, path: AppRoutePaths.communityAbout),
  ];
}
