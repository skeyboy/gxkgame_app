import 'dart:async';
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_l10n/gxk_l10n.dart';
import 'package:gxk_module_auth/src/presentation/pages/forgot_password_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/login_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/profile_page.dart';
import 'package:gxk_module_auth/src/presentation/pages/register_page.dart';
import 'package:gxk_module_auth/src/presentation/state/auth_controller.dart';
import 'package:gxk_module_auth/src/presentation/state/profile_providers.dart';

class _FakeAuthRepository implements AuthRepository {
  AuthSession? session;
  final List<String> events = <String>[];
  String? sentRegisterEmail;
  String? sentResetEmail;
  String? registeredPassword;
  String? submittedNewPassword;

  @override
  AuthSession? get currentSession => session;

  @override
  Stream<AuthSession?> watchSession() => Stream<AuthSession?>.value(session);

  @override
  Future<AuthSession> login({required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<AuthSession> register({
    required String email,
    required String name,
    required String code,
    required String password,
  }) async {
    events.add('register:$email:$name:$code');
    registeredPassword = password;
    return AuthSession(
      token: 'jwt',
      user: AuthUser(userId: '1', name: name, email: email),
    );
  }

  @override
  Future<void> sendRegisterCode(String email) async {
    sentRegisterEmail = email;
    events.add('sendRegisterCode:$email');
  }

  @override
  Future<void> sendResetCode(String email) async {
    sentResetEmail = email;
    events.add('sendResetCode:$email');
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    events.add('resetPassword:$email:$code');
    submittedNewPassword = newPassword;
  }

  @override
  Future<void> logout() async {
    events.add('logout');
    session = null;
  }
}

class _FakeProfileRepository implements ProfileRepository {
  final List<String> events = <String>[];
  UserProfile profile = const UserProfile(id: '1', name: 'alice', points: 7);

  @override
  Future<UserProfile> fetchProfile() async {
    events.add('fetchProfile');
    return profile;
  }

  @override
  Future<void> saveProfile({required String name, String? email}) async {
    events.add('saveProfile:$name');
    profile = profile.copyWith(name: name, email: email ?? profile.email);
  }

  @override
  Future<void> changePassword({required String oldPassword, required String newPassword}) async {
    events.add('changePassword');
  }
}

/// Serves a 1x1 transparent PNG so brand logo assets resolve in widget tests.
class _PngAssetBundle extends AssetBundle {
  static final ByteData _pixel = ByteData.sublistView(
    Uint8List.fromList(
      base64.decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j6WcAAAAASUVORK5CYII=',
      ),
    ),
  );

  @override
  Future<ByteData> load(String key) async => _pixel;

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) async {
    if (key.endsWith('AssetManifest.bin')) {
      return parser(StandardMessageCodec().encodeMessage(<String, dynamic>{})!);
    }
    return super.loadStructuredBinaryData<T>(key, parser);
  }

  @override
  Future<void> clear() async {}

  @override
  String toString() => '_PngAssetBundle';
}

Widget _wrap(Widget page, AuthRepository auth, ProfileRepository profile) {
  final RootStackRouter router = RootStackRouter.build(
    routes: <AutoRoute>[
      AutoRoute(
        page: PageInfo('TestPage', builder: (_) => page),
        path: '/',
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      profileRepositoryProvider.overrideWithValue(profile),
    ],
    child: TranslationProvider(
      child: DefaultAssetBundle(
        bundle: _PngAssetBundle(),
        child: MaterialApp.router(
          routerConfig: router.config(),
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[],
        ),
      ),
    ),
  );
}

Future<void> _pumpPage(
  WidgetTester tester,
  Widget page,
  AuthRepository auth,
  ProfileRepository profile,
) async {
  tester.view.physicalSize = const Size(1200, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
  await tester.pumpWidget(_wrap(page, auth, profile));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('RegisterPage validates and submits via AuthRepository', (WidgetTester tester) async {
    final _FakeAuthRepository auth = _FakeAuthRepository();
    await _pumpPage(tester, const RegisterPage(), auth, _FakeProfileRepository());

    await tester.tap(find.text('注册'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('用户名需为 3–50 个字符'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'alice');
    await tester.enterText(find.byType(TextFormField).at(1), 'alice@gxk.com');
    await tester.tap(find.text('发送验证码'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.sentRegisterEmail, 'alice@gxk.com');

    await tester.enterText(find.byType(TextFormField).at(2), '123456');
    await tester.enterText(find.byType(TextFormField).at(3), 'secret1');
    await tester.enterText(find.byType(TextFormField).at(4), 'secret1');
    await tester.tap(find.text('注册'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(auth.events, contains('register:alice@gxk.com:alice:123456'));
    expect(auth.registeredPassword, 'secret1');
  });

  testWidgets('ForgotPasswordPage sends code and resets password', (WidgetTester tester) async {
    final _FakeAuthRepository auth = _FakeAuthRepository();
    await _pumpPage(tester, const ForgotPasswordPage(), auth, _FakeProfileRepository());

    await tester.enterText(find.byType(TextFormField).at(0), 'alice@gxk.com');
    await tester.tap(find.text('发送验证码'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(auth.sentResetEmail, 'alice@gxk.com');

    await tester.enterText(find.byType(TextFormField).at(1), '654321');
    await tester.enterText(find.byType(TextFormField).at(2), 'new-secret');
    await tester.tap(find.text('重置密码'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(auth.events, contains('resetPassword:alice@gxk.com:654321'));
    expect(auth.submittedNewPassword, 'new-secret');
  });

  testWidgets('ProfilePage guides guests to login', (WidgetTester tester) async {
    await _pumpPage(tester, const ProfilePage(), _FakeAuthRepository(), _FakeProfileRepository());

    expect(find.text('未登录，登录后可查看与编辑个人资料'), findsOneWidget);
    expect(find.text('登录'), findsOneWidget);
  });

  testWidgets('ProfilePage shows membership and edits nickname', (WidgetTester tester) async {
    final _FakeAuthRepository auth = _FakeAuthRepository()
      ..session = AuthSession(
        token: 'jwt',
        user: AuthUser(userId: '1', name: 'alice'),
      );
    final _FakeProfileRepository profile = _FakeProfileRepository()
      ..profile = const UserProfile(
        id: '1',
        name: 'alice',
        email: 'alice@gxk.com',
        points: 12,
        isPermanent: true,
        isAdmin: true,
      );
    await _pumpPage(tester, const ProfilePage(), auth, profile);

    expect(find.text('永久会员'), findsOneWidget);
    expect(find.text('管理员'), findsOneWidget);
    expect(find.text('积分 12'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'bob');
    await tester.tap(find.text('保存资料'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(profile.events, contains('saveProfile:bob'));
  });

  testWidgets('LoginPage links to register and forgot-password pages', (WidgetTester tester) async {
    final _FakeAuthRepository auth = _FakeAuthRepository();
    final RootStackRouter router = RootStackRouter.build(
      routes: <AutoRoute>[
        AutoRoute(page: PageInfo('LoginTestPage', builder: (_) => const LoginPage()), path: '/'),
        AutoRoute(
          page: PageInfo(
            'RegisterTestPage',
            builder: (_) => const Scaffold(body: Text('register-page')),
          ),
          path: '/register',
        ),
        AutoRoute(
          page: PageInfo(
            'ForgotTestPage',
            builder: (_) => const Scaffold(body: Text('forgot-page')),
          ),
          path: '/forgot-password',
        ),
      ],
    );
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: TranslationProvider(
          child: DefaultAssetBundle(
            bundle: _PngAssetBundle(),
            child: MaterialApp.router(routerConfig: router.config()),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('还没有账号？'), findsOneWidget);
    expect(find.text('忘记密码？'), findsOneWidget);

    await tester.tap(find.text('立即注册'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.register);
    expect(find.text('register-page'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('忘记密码？'));
    await tester.pumpAndSettle();
    expect(router.currentPath, AppRoutePaths.forgotPassword);
    expect(find.text('forgot-page'), findsOneWidget);
  });
}
