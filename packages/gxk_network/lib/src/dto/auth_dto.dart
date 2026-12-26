import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_dto.freezed.dart';
part 'auth_dto.g.dart';

/// `POST /auth/login` body. Field names are PascalCase on the wire; [password]
/// must already be AES-encrypted (Base64) by the auth repository.
@freezed
abstract class LoginRequestDto with _$LoginRequestDto {
  const factory LoginRequestDto({
    @JsonKey(name: 'Email') required String email,
    @JsonKey(name: 'Password') required String password,
  }) = _LoginRequestDto;

  factory LoginRequestDto.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestDtoFromJson(json);
}

@freezed
abstract class SendEmailCodeRequestDto with _$SendEmailCodeRequestDto {
  const factory SendEmailCodeRequestDto({required String email}) = _SendEmailCodeRequestDto;

  factory SendEmailCodeRequestDto.fromJson(Map<String, dynamic> json) =>
      _$SendEmailCodeRequestDtoFromJson(json);
}

/// `POST /auth/register` body; [password] is AES-encrypted.
@freezed
abstract class RegisterRequestDto with _$RegisterRequestDto {
  const factory RegisterRequestDto({
    required String email,
    required String name,
    required String password,
    @Default('新用户') String surname,
    required String code,
  }) = _RegisterRequestDto;

  factory RegisterRequestDto.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestDtoFromJson(json);
}

/// `POST /auth/resetPassword` body; [newPassword] is AES-encrypted.
@freezed
abstract class ResetPasswordRequestDto with _$ResetPasswordRequestDto {
  const factory ResetPasswordRequestDto({
    required String email,
    required String code,
    required String newPassword,
  }) = _ResetPasswordRequestDto;

  factory ResetPasswordRequestDto.fromJson(Map<String, dynamic> json) =>
      _$ResetPasswordRequestDtoFromJson(json);
}

/// Envelope of login / register: `data.token` + profile fields.
@freezed
abstract class LoginEnvelopeDto with _$LoginEnvelopeDto {
  const factory LoginEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    LoginDataDto? data,
  }) = _LoginEnvelopeDto;

  factory LoginEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$LoginEnvelopeDtoFromJson(json);
}

/// Login payload. The web client stores `data` as the user profile and reads
/// `data.token` + `data.userId`; nested `user` is tolerated for forward
/// compatibility.
@freezed
abstract class LoginDataDto with _$LoginDataDto {
  const factory LoginDataDto({
    String? token,
    String? userId,
    String? email,
    String? name,
    String? surname,
    String? expTime,
    bool? isPremium,
    bool? isAdmin,
    AuthUserDto? user,
  }) = _LoginDataDto;

  factory LoginDataDto.fromJson(Map<String, dynamic> json) => _$LoginDataDtoFromJson(json);
}

@freezed
abstract class AuthUserDto with _$AuthUserDto {
  const factory AuthUserDto({
    String? userId,
    String? email,
    String? name,
    String? surname,
    String? expTime,
    bool? isPremium,
    bool? isAdmin,
  }) = _AuthUserDto;

  factory AuthUserDto.fromJson(Map<String, dynamic> json) => _$AuthUserDtoFromJson(json);
}

/// Generic acknowledgement for endpoints that only return `{code, message}`.
@freezed
abstract class ApiAckDto with _$ApiAckDto {
  const factory ApiAckDto({
    @Default(0) int code,
    @Default('') String message,
    Object? data,
  }) = _ApiAckDto;

  factory ApiAckDto.fromJson(Map<String, dynamic> json) => _$ApiAckDtoFromJson(json);
}
