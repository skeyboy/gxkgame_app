import 'package:flutter_test/flutter_test.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_auth/src/data/auth_mapper.dart';
import 'package:gxk_module_auth/src/data/profile_repository_impl.dart';
import 'package:gxk_network/gxk_network.dart';

class _FakeInteractionApi implements InteractionApi {
  String? requestedUserId;
  SaveUserRequestDto? lastSaveUser;
  UserInfoEnvelopeDto? userInfoResponse;
  ApiAckDto saveUserResponse = const ApiAckDto();

  @override
  Future<UserInfoEnvelopeDto> fetchUserInfo(String id) async {
    requestedUserId = id;
    return userInfoResponse ?? const UserInfoEnvelopeDto();
  }

  @override
  Future<ApiAckDto> saveUser(SaveUserRequestDto body) async {
    lastSaveUser = body;
    return saveUserResponse;
  }

  @override
  Future<ApiAckDto> saveNote(SaveNoteRequestDto body) => throw UnimplementedError();

  @override
  Future<ApiAckDto> updateNote(UpdateNoteRequestDto body) => throw UnimplementedError();

  @override
  Future<ApiAckDto> userFav(UserFavRequestDto body) => throw UnimplementedError();

  @override
  Future<FavoriteListEnvelopeDto> fetchFavList({int? page, int? pageSize}) =>
      throw UnimplementedError();

  @override
  Future<ApiAckDto> saveDownloadLog(SaveDownloadLogRequestDto body) => throw UnimplementedError();

  @override
  Future<FetchLinkEnvelopeDto> fetchUrl({required String url, String? articleId, int? type}) =>
      throw UnimplementedError();

  @override
  Future<FetchLinkEnvelopeDto> fetchPanLink({required String url, String? articleId}) =>
      throw UnimplementedError();

  @override
  Future<GamePurchasedEnvelopeDto> isGamePurchased({required String articleId}) =>
      throw UnimplementedError();
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.session});

  AuthSession? session;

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
  }) => throw UnimplementedError();

  @override
  Future<void> sendRegisterCode(String email) => throw UnimplementedError();

  @override
  Future<void> sendResetCode(String email) => throw UnimplementedError();

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => throw UnimplementedError();

  @override
  Future<void> logout() => throw UnimplementedError();
}

AuthSession _signedIn() => AuthSession(
  token: 'jwt',
  user: AuthUser(userId: '42', email: 'a@b.com', name: 'alice'),
);

void main() {
  final FieldCipher cipher = FieldCipher(FieldCryptoSpec.gxkgame);

  group('profile mappers', () {
    test('UserInfoDto maps id, points, membership and expiry', () {
      final UserProfile profile = const UserInfoDto(
        userId: '77',
        name: 'bob',
        email: 'bob@gxk.com',
        points: '18',
        isVip: true,
        isAdmin: true,
        expTime: '06/11/2027 16:22:04',
      ).toProfile();

      expect(profile.id, '77');
      expect(profile.name, 'bob');
      expect(profile.email, 'bob@gxk.com');
      expect(profile.points, 18);
      expect(profile.isPermanent, isTrue);
      expect(profile.isAdmin, isTrue);
      expect(profile.vipExpireDate, DateTime(2027, 6, 11, 16, 22, 4));
    });

    test('AuthUser provides a session fallback profile', () {
      final UserProfile profile = _signedIn().user.toProfile();
      expect(profile.id, '42');
      expect(profile.name, 'alice');
      expect(profile.email, 'a@b.com');
      expect(profile.isPermanent, isFalse);
    });
  });

  group('ProfileRepositoryImpl', () {
    test('fetchProfile queries userInfo with current user id', () async {
      final _FakeInteractionApi api = _FakeInteractionApi()
        ..userInfoResponse = const UserInfoEnvelopeDto(
          code: 0,
          data: UserInfoDto(id: '42', name: 'alice', points: 9, expTime: '2027-01-02'),
        );
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        api,
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );

      final UserProfile profile = await repo.fetchProfile();
      expect(api.requestedUserId, '42');
      expect(profile.name, 'alice');
      expect(profile.points, 9);
      expect(profile.vipExpireDate, DateTime.parse('2027-01-02'));
    });

    test('fetchProfile throws unauthorized when signed out', () async {
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        _FakeInteractionApi(),
        cipher,
        _FakeAuthRepository(),
      );
      await expectLater(repo.fetchProfile(), throwsA(isA<AppFailure>()));
    });

    test('fetchProfile translates business errors', () async {
      final _FakeInteractionApi api = _FakeInteractionApi()
        ..userInfoResponse = const UserInfoEnvelopeDto(code: 500, message: '服务异常');
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        api,
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );

      try {
        await repo.fetchProfile();
        fail('expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure.kind, FailureKind.business);
        expect(failure.code, 500);
        expect(failure.message, '服务异常');
      }
    });

    test('saveProfile trims and submits name/email with user id', () async {
      final _FakeInteractionApi api = _FakeInteractionApi();
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        api,
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );

      await repo.saveProfile(name: '  new name  ', email: ' new@gxk.com ');
      expect(api.lastSaveUser?.id, '42');
      expect(api.lastSaveUser?.name, 'new name');
      expect(api.lastSaveUser?.email, 'new@gxk.com');
    });

    test('saveProfile rejects invalid name lengths', () async {
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        _FakeInteractionApi(),
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );
      await expectLater(repo.saveProfile(name: 'a'), throwsA(isA<AppFailure>()));
    });

    test('changePassword encrypts both passwords via FieldCipher', () async {
      final _FakeInteractionApi api = _FakeInteractionApi();
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        api,
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );

      await repo.changePassword(oldPassword: 'old-pass', newPassword: 'new-pass');
      expect(api.lastSaveUser?.id, '42');
      expect(cipher.decrypt(api.lastSaveUser!.oldPassword!), 'old-pass');
      expect(cipher.decrypt(api.lastSaveUser!.newPassword!), 'new-pass');
      expect(api.lastSaveUser!.oldPassword, isNot('old-pass'));
    });

    test('saveUser business failure is surfaced as AppFailure', () async {
      final _FakeInteractionApi api = _FakeInteractionApi()
        ..saveUserResponse = const ApiAckDto(code: 403, message: '原密码错误');
      final ProfileRepositoryImpl repo = ProfileRepositoryImpl(
        api,
        cipher,
        _FakeAuthRepository(session: _signedIn()),
      );

      try {
        await repo.changePassword(oldPassword: 'wrong', newPassword: 'new-pass');
        fail('expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure.kind, FailureKind.business);
        expect(failure.message, '原密码错误');
      }
    });
  });
}
