import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_module_system/src/presentation/pages/about_page.dart';
import 'package:gxk_module_system/src/presentation/pages/game_box_page.dart';
import 'package:gxk_module_system/src/presentation/pages/settings_page.dart';
import 'package:gxk_module_system/src/presentation/pages/support_page.dart';
import 'package:gxk_module_system/src/presentation/state/system_providers.dart';

class _FakeSystemRepository implements SystemRepository {
  _FakeSystemRepository({this.links = const <String>[]});

  final List<String> links;
  int clearCalls = 0;

  @override
  Future<List<String>> fetchBoxDownloadLinks() async => links;

  @override
  Future<void> clearCache() async {
    clearCalls++;
  }
}

class _FakeMembershipNavigator implements MembershipNavigator {
  int supportCalls = 0;

  @override
  Future<void> openMe() => Future<void>.value();

  @override
  Future<void> openSupport() async {
    supportCalls++;
  }

  @override
  Future<void> openCheckin() => Future<void>.value();

  @override
  Future<void> openLottery() => Future<void>.value();

  @override
  Future<void> openLimitedLottery() => Future<void>.value();

  @override
  Future<void> openActivate() => Future<void>.value();

  @override
  Future<void> openFavorites() => Future<void>.value();

  @override
  Future<void> openDownloads() => Future<void>.value();

  @override
  Future<void> openOrders() => Future<void>.value();
}

Widget _wrap(Widget child, {SystemRepository? repository, MembershipNavigator? membership}) =>
    ProviderScope(
      overrides: [
        if (repository != null) systemRepositoryProvider.overrideWithValue(repository),
        if (membership != null) systemMembershipNavigatorProvider.overrideWithValue(membership),
      ],
      child: MaterialApp(home: child),
    );

void main() {
  testWidgets('GameBoxPage shows features, version and download links on desktop', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const SystemGameBoxPage(),
        repository: _FakeSystemRepository(links: <String>['https://example.com/box.exe']),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('更新库盒子'), findsOneWidget);
    expect(find.text('核心特性'), findsOneWidget);
    expect(find.text('版本信息'), findsOneWidget);
    expect(find.text('下载地址'), findsOneWidget);
    expect(find.text('https://example.com/box.exe'), findsOneWidget);
    expect(find.text('请在 PC 端体验'), findsNothing);
  });

  testWidgets('GameBoxPage shows PC-only hint on mobile widths', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const SystemGameBoxPage(),
        repository: _FakeSystemRepository(links: <String>['https://example.com/box.exe']),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('请在 PC 端体验'), findsOneWidget);
    expect(find.text('下载地址'), findsNothing);
  });

  testWidgets('SystemAboutPage renders static sections', (WidgetTester tester) async {
    await tester.pumpWidget(_wrap(const SystemAboutPage()));
    await tester.pumpAndSettle();

    expect(find.text('关于我们'), findsWidgets);
    expect(find.text('赞赏码'), findsOneWidget);
    expect(find.text('微信公众号'), findsOneWidget);
    expect(find.text('小程序'), findsOneWidget);
    expect(find.text('免责声明'), findsOneWidget);
  });

  testWidgets('SystemSupportPage renders static tiers without MembershipNavigator', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrap(const SystemSupportPage()));
    await tester.pumpAndSettle();

    expect(find.text('包月会员（30 天）'), findsOneWidget);
    expect(find.text('季度会员（90 天）'), findsOneWidget);
    expect(find.text('永久会员'), findsOneWidget);
    expect(find.text('8 赞助币'), findsOneWidget);
    expect(find.text('20 赞助币'), findsOneWidget);
    expect(find.text('49 赞助币'), findsOneWidget);
  });

  testWidgets('SystemSupportPage delegates to MembershipNavigator when registered', (
    WidgetTester tester,
  ) async {
    final _FakeMembershipNavigator membership = _FakeMembershipNavigator();
    await tester.pumpWidget(_wrap(const SystemSupportPage(), membership: membership));
    await tester.pumpAndSettle();

    expect(membership.supportCalls, 1);
    expect(find.text('正在前往赞赏会员页…'), findsOneWidget);
  });

  testWidgets('SystemSettingsPage changes theme and clears cache', (WidgetTester tester) async {
    final _FakeSystemRepository repository = _FakeSystemRepository();
    await tester.pumpWidget(_wrap(const SystemSettingsPage(), repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('主题'), findsOneWidget);
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('清除缓存'), findsWidgets);
    expect(find.text('关于我们'), findsNothing);

    await tester.tap(find.text('深色'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('清除缓存').last);
    await tester.pumpAndSettle();

    expect(repository.clearCalls, 1);
    expect(find.text('缓存已清除'), findsOneWidget);
  });
}
