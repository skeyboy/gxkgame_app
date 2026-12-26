import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'auth_api.g.dart';

/// Auth endpoints. Passwords in request bodies must already be AES-encrypted
/// with `FieldCipher` (same key/iv as field encryption) — see
/// `AuthRepositoryImpl` in `gxk_module_auth`.
@RestApi()
abstract class AuthApi {
  factory AuthApi(Dio dio, {String? baseUrl}) = _AuthApi;

  @POST('/auth/login')
  Future<LoginEnvelopeDto> login(@Body() LoginRequestDto body);

  @POST('/auth/sendRegisterCode')
  Future<ApiAckDto> sendRegisterCode(@Body() SendEmailCodeRequestDto body);

  @POST('/auth/register')
  Future<LoginEnvelopeDto> register(@Body() RegisterRequestDto body);

  @POST('/auth/sendResetCode')
  Future<ApiAckDto> sendResetCode(@Body() SendEmailCodeRequestDto body);

  @POST('/auth/resetPassword')
  Future<ApiAckDto> resetPassword(@Body() ResetPasswordRequestDto body);
}
