import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_models.freezed.dart';

/// Account profile returned by the auth endpoints.
@freezed
abstract class AuthUser with _$AuthUser {
  const factory AuthUser({
    required String userId,
    String? email,
    String? name,
    String? surname,
    DateTime? expTime,
    @Default(false) bool isPremium,
    @Default(false) bool isAdmin,
  }) = _AuthUser;
}

/// Access token plus the signed-in user.
@freezed
abstract class AuthSession with _$AuthSession {
  const factory AuthSession({
    required String token,
    required AuthUser user,
  }) = _AuthSession;

  const AuthSession._();

  bool get isPremium => user.isPremium;
}
