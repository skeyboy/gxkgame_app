import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:get_it/get_it.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';

part 'auth_controller.freezed.dart';

/// Resolves the [AuthRepository] contract from the DI container.
final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>(
  (Ref ref) => GetIt.I<AuthRepository>(),
);

final NotifierProvider<AuthController, AuthState> authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// UI state of the login flow.
@freezed
abstract class AuthState with _$AuthState {
  const factory AuthState({
    AuthSession? session,
    @Default(false) bool submitting,
    String? errorMessage,
  }) = _AuthState;
}

/// Drives [AuthRepository.login] and exposes submitting / error / session.
class AuthController extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() => AuthState(session: _repository.currentSession);

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(submitting: true, errorMessage: null);
    try {
      final AuthSession session = await _repository.login(email: email, password: password);
      state = AuthState(session: session);
      return true;
    } on AppFailure catch (failure) {
      state = state.copyWith(submitting: false, errorMessage: failure.message);
      return false;
    } catch (error) {
      state = state.copyWith(submitting: false, errorMessage: error.toString());
      return false;
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthState();
  }
}
