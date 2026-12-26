import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_membership/src/presentation/l10n/membership_labels.dart';
import 'package:gxk_module_membership/src/presentation/pages/checkin_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/downloads_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/favorites_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/me_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/orders_page.dart';
import 'package:gxk_module_membership/src/presentation/pages/support_page.dart';
import 'package:gxk_module_membership/src/presentation/state/membership_providers.dart';

const AuthSession _session = AuthSession(
  token: 'jwt',
  user: AuthUser(userId: '1', name: '测试用户', email: 'test@gxkgame.com'),
);

class _StaticMembershipRepository implements MembershipRepository {
  int checkinCalls = 0;

  @override
  Future<PointsInfo> fetchPointsInfo() async => PointsInfo(
    points: 18,
    continuousDays: 3,
    userName: '测试用户',
    email: 'test@gxkgame.com',
    isVip: true,
    vipExpireDate: DateTime(2027, 1, 1),
  );

  @override
  Future<CheckinResult> checkin() async {
    checkinCalls++;
    return const CheckinResult(pointsAwarded: 2, continuousDays: 4, message: '打卡成功');
  }

  @override
  Future<LotteryResult> lottery() async => const LotteryResult(days: 7);

  @override
  Future<LotteryResult> limitedLottery() async => const LotteryResult(days: 2);

  @override
  Future<RedeemResult> redeemCode(String code) async => const RedeemResult(days: 30);

  @override
  Future<List<PaymentOrder>> fetchPaidList() async => const <PaymentOrder>[
    PaymentOrder(orderId: 'ORD-1', status: 'SUCCESS', amount: 8),
  ];
}

class _StaticFavoriteRepository implements FavoriteRepository {
  @override
  Future<List<FavoriteItem>> fetchFavorites({int page = 1, int pageSize = 20}) async =>
      const <FavoriteItem>[FavoriteItem(articleId: 'a1', title: '黑神话：悟空', categoryName: '动作游戏')];

  @override
  Future<void> toggleFavorite(String articleId, bool favorite) async {}

  @override
  Future<List<DownloadRecord>> fetchDownloadLogs({int page = 1, int pageSize = 20}) async =>
      const <DownloadRecord>[DownloadRecord(articleId: 'a1', title: '黑神话：悟空', action: 'download')];

  @override
  Future<void> saveDownloadLog({
    required String articleId,
    required String action,
    String? downloadType,
  }) async {}
}

Widget _wrap(Widget child, {AuthSession? session, MembershipRepository? membership}) {
  return ProviderScope(
    overrides: [
      membershipSessionProvider.overrideWith((Ref ref) => Stream<AuthSession?>.value(session)),
      membershipRepositoryProvider.overrideWithValue(membership ?? _StaticMembershipRepository()),
      membershipFavoriteRepositoryProvider.overrideWithValue(_StaticFavoriteRepository()),
    ],
    child: TranslationProvider(child: MaterialApp(home: child)),
  );
}

void main() {
  final MembershipLabels labels = MembershipLabels.of();

  testWidgets('MePage prompts login for guests', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const MePage()));
    await tester.pumpAndSettle();

    expect(find.text(labels.loginRequired), findsOneWidget);
    expect(find.text(labels.loginNow), findsOneWidget);
  });

  testWidgets('MePage renders profile, VIP badge and 8 grid entries', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const MePage(), session: _session));
    await tester.pumpAndSettle();

    expect(find.text('测试用户'), findsWidgets);
    expect(find.text('test@gxkgame.com'), findsOneWidget);
    expect(find.text(labels.permanentVip), findsNothing);
    expect(find.text(labels.vip), findsWidgets);
    expect(find.text(labels.favorites), findsOneWidget);
    expect(find.text(labels.downloads), findsOneWidget);
    expect(find.text(labels.checkin), findsOneWidget);
    expect(find.text(labels.lottery), findsOneWidget);
    expect(find.text(labels.activate), findsOneWidget);
    expect(find.text(labels.support), findsWidgets);
    expect(find.text(labels.orders), findsOneWidget);
    expect(find.text(labels.settings), findsOneWidget);
    expect(find.text(labels.limitedLottery), findsOneWidget);
  });

  testWidgets('CheckinPage displays points and calls checkin', (WidgetTester tester) async {
    final _StaticMembershipRepository repo = _StaticMembershipRepository();
    await tester.pumpWidget(_wrap(const CheckinPage(), session: _session, membership: repo));
    await tester.pumpAndSettle();

    expect(find.text('18'), findsWidgets);
    expect(find.text(labels.notCheckedInToday), findsOneWidget);
    await tester.tap(find.text(labels.checkinNow));
    await tester.pumpAndSettle();

    expect(repo.checkinCalls, 1);
    expect(find.textContaining('打卡成功'), findsOneWidget);
  });

  testWidgets('SupportPage renders three tiers and mini-program free note', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const SupportPage(), session: _session));
    await tester.pumpAndSettle();

    expect(find.text(labels.monthlyPlan), findsOneWidget);
    expect(find.text(labels.quarterlyPlan), findsOneWidget);
    expect(find.text(labels.lifetimePlan), findsOneWidget);
    expect(find.text(labels.coins(8)), findsOneWidget);
    expect(find.text(labels.coins(20)), findsOneWidget);
    expect(find.text(labels.coins(49)), findsOneWidget);
    expect(find.text(labels.miniProgramFree), findsOneWidget);
  });

  testWidgets('Favorites / Downloads / Orders pages render snapshots', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const FavoritesPage(), session: _session));
    await tester.pumpAndSettle();
    expect(find.text('黑神话：悟空'), findsOneWidget);

    await tester.pumpWidget(_wrap(const DownloadsPage(), session: _session));
    await tester.pumpAndSettle();
    expect(find.text('黑神话：悟空'), findsOneWidget);
    expect(find.text(labels.actionDownload), findsOneWidget);

    await tester.pumpWidget(_wrap(const OrdersPage(), session: _session));
    await tester.pumpAndSettle();
    expect(find.text('ORD-1'), findsOneWidget);
  });
}
