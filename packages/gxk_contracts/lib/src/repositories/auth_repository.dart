import '../models/auth_models.dart';

/// Auth domain contract — implemented by `gxk_module_auth`, resolved via DI.
///
/// Passwords travel AES-encrypted (same key/iv as field encryption); callers
/// pass plaintext and the implementation encrypts before sending.
abstract interface class AuthRepository {
  AuthSession? get currentSession;

  /// Emits the current session immediately, then every change (login/logout).
  Stream<AuthSession?> watchSession();

  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession> register({
    required String email,
    required String name,
    required String code,
    required String password,
  });

  Future<void> sendRegisterCode(String email);

  Future<void> sendResetCode(String email);

  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  });

  Future<void> logout();
}
