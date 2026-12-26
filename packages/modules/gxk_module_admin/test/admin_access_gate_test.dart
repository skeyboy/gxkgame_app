import 'package:gxk_core/gxk_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';

import 'admin_test_helpers.dart';
import '../lib/src/presentation/state/admin_providers.dart';
import '../lib/src/presentation/widgets/admin_scaffold.dart';

Widget _wrap(Widget child, {AuthRepository? auth, ProfileRepository? profile}) => ProviderScope(
  overrides: [
    if (auth != null) adminAuthRepositoryProvider.overrideWithValue(auth),
    if (profile != null) adminProfileRepositoryProvider.overrideWithValue(profile),
  ],
  child: MaterialApp(home: child),
);

void main() {
  testWidgets('AdminPageFrame denies guests with a login hint', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const AdminPageFrame(title: '游戏列表', child: Text('SECRET_CONTENT')),
        auth: FakeAuthRepository(null),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('请先登录管理员账号'), findsOneWidget);
    expect(find.text('SECRET_CONTENT'), findsNothing);
    expect(find.text('后台管理（16）'), findsNothing);
  });

  testWidgets('AdminPageFrame grants access when session user is admin and shows 16 entries', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const AdminPageFrame(title: '游戏列表', child: Text('SECRET_CONTENT')),
        auth: FakeAuthRepository(sessionOf(isAdmin: true, name: 'root')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECRET_CONTENT'), findsOneWidget);
    expect(find.text('root'), findsOneWidget);
    expect(find.text('后台管理（16）'), findsOneWidget);
    for (final String label in <String>['游戏列表', '预发布', '回收站', '内容编辑', '激活码生成', '管理端资料']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('AdminPageFrame falls back to ProfileRepository for isAdmin', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _wrap(
        const AdminPageFrame(title: '数据统计', child: Text('SECRET_CONTENT')),
        auth: FakeAuthRepository(sessionOf(isAdmin: false)),
        profile: FakeProfileRepository(
          profile: const UserProfile(id: 'u1', name: 'manager', isAdmin: true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECRET_CONTENT'), findsOneWidget);
    expect(find.text('manager'), findsOneWidget);
  });

  testWidgets('AdminPageFrame maps profile failures to AppFailure message', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AdminPageFrame(title: '数据统计', child: Text('SECRET_CONTENT')),
        auth: FakeAuthRepository(sessionOf(isAdmin: false)),
        profile: FakeProfileRepository(error: const AppFailure.business(403, '无管理员权限')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECRET_CONTENT'), findsNothing);
    expect(find.text('无管理员权限'), findsOneWidget);
  });

  testWidgets('AdminPageFrame denies non-admin users', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(
        const AdminPageFrame(title: '用户列表', child: Text('SECRET_CONTENT')),
        auth: FakeAuthRepository(sessionOf(isAdmin: false)),
        profile: FakeProfileRepository(profile: const UserProfile(id: 'u1', isAdmin: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SECRET_CONTENT'), findsNothing);
    expect(find.text('当前账号无管理权限'), findsOneWidget);
  });
}
