import 'package:auto_route/auto_route.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_membership/src/presentation/pages/activate_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/checkin_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/downloads_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/favorites_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/limited_lottery_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/lottery_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/me_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/orders_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/support_page.dart';
import 'package:gxk_module_membership/src/router/membership_route_paths.dart';

part 'membership_module_router.gr.dart';

/// Module-local router: routes are declared next to the pages they own and
/// merged into the app root router through [AppModule.routes].
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class MembershipModuleRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => <AutoRoute>[
    AutoRoute(page: MeRoute.page, path: AppRoutePaths.me),
    AutoRoute(page: FavoritesRoute.page, path: AppRoutePaths.meFavorites),
    AutoRoute(page: DownloadsRoute.page, path: AppRoutePaths.meDownloads),
    AutoRoute(page: OrdersRoute.page, path: MembershipRoutePaths.meOrders),
    AutoRoute(page: CheckinRoute.page, path: AppRoutePaths.membershipCheckin),
    AutoRoute(page: LotteryRoute.page, path: AppRoutePaths.membershipLottery),
    AutoRoute(page: LimitedLotteryRoute.page, path: AppRoutePaths.membershipLimitedLottery),
    AutoRoute(page: ActivateRoute.page, path: AppRoutePaths.membershipActivate),
    AutoRoute(page: SupportRoute.page, path: AppRoutePaths.membershipSupport),
  ];
}
