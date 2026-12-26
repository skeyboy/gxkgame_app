import 'dart:async';

import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_module_auth/src/data/auth_mapper.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Default [AuthRepository].
///
/// Passwords are encrypted with the same AES-256-CBC [FieldCipher] that
/// protects response fields before they are sent to `/auth/*`; the bearer token
/// is handed to [AuthTokenStore] so the network interceptor can attach it.
@Singleton(as: AuthRepository)
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._api, this._cipher, this._tokenStore);

  final AuthApi _api;
  final FieldCipher _cipher;
  final AuthTokenStore _tokenStore;
  final StreamController<AuthSession?> _changes = StreamController<AuthSession?>.broadcast();

  AuthSession? _current;

  @override
  AuthSession? get currentSession => _current;

  @override
  Stream<AuthSession?> watchSession() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    final LoginEnvelopeDto dto = await guardGxkApi(
      () => _api.login(
        LoginRequestDto(email: email.trim(), password: _cipher.encrypt(password)),
      ),
    );
    return _completeAuth(dto);
  }

  @override
  Future<AuthSession> register({
    required String email,
    required String name,
    required String code,
    required String password,
  }) async {
    final LoginEnvelopeDto dto = await guardGxkApi(
      () => _api.register(
        RegisterRequestDto(
          email: email.trim(),
          name: name.trim(),
          password: _cipher.encrypt(password),
          code: code.trim(),
        ),
      ),
    );
    return _completeAuth(dto);
  }

  @override
  Future<void> sendRegisterCode(String email) => _ack(
        () => _api.sendRegisterCode(SendEmailCodeRequestDto(email: email.trim())),
        '发送验证码失败',
      );

  @override
  Future<void> sendResetCode(String email) => _ack(
        () => _api.sendResetCode(SendEmailCodeRequestDto(email: email.trim())),
        '发送验证码失败',
      );

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _ack(
        () => _api.resetPassword(
          ResetPasswordRequestDto(
            email: email.trim(),
            code: code.trim(),
            newPassword: _cipher.encrypt(newPassword),
          ),
        ),
        '重置密码失败',
      );

  @override
  Future<void> logout() async {
    _tokenStore.clearToken();
    _current = null;
    _changes.add(null);
  }

  AuthSession _completeAuth(LoginEnvelopeDto dto) {
    final LoginDataDto? data = dto.data;
    final String? token = data?.token;
    if (dto.code != 0 || data == null || token == null || token.isEmpty) {
      throw AppFailure.business(
        dto.code == 0 ? -1 : dto.code,
        dto.message.isEmpty ? '登录失败' : dto.message,
      );
    }
    final AuthSession session = AuthSession(token: token, user: data.toUser());
    _tokenStore.saveToken(token);
    _current = session;
    _changes.add(session);
    return session;
  }

  Future<void> _ack(Future<ApiAckDto> Function() call, String fallback) async {
    final ApiAckDto dto = await guardGxkApi(call);
    if (dto.code != 0) {
      throw AppFailure.business(dto.code, dto.message.isEmpty ? fallback : dto.message);
    }
  }
}
