import 'package:dio/dio.dart';
import 'package:gxk_core/gxk_core.dart';
import 'package:gxk_network/src/api/activity_api.dart';
import 'package:gxk_network/src/api/admin_api.dart';
import 'package:gxk_network/src/api/auth_api.dart';
import 'package:gxk_network/src/api/catalog_api.dart';
import 'package:gxk_network/src/api/community_api.dart';
import 'package:gxk_network/src/api/game_api.dart';
import 'package:gxk_network/src/api/interaction_api.dart';
import 'package:gxk_network/src/api/pay_api.dart';
import 'package:gxk_network/src/client/auth_interceptor.dart';
import 'package:gxk_network/src/client/field_decrypt_interceptor.dart';
import 'package:gxk_network/src/client/gxk_error_interceptor.dart';
import 'package:gxk_network/src/config/gxk_api_config.dart';
import 'package:injectable/injectable.dart';

/// Micro-package entry point -> `GxkNetworkPackageModule`.
@InjectableInit.microPackage()
void initNetworkPackage() {}

/// Network providers registered into the shared GetIt container.
@module
abstract class GxkNetworkModule {
  @lazySingleton
  GxkApiConfig get apiConfig => const GxkApiConfig();

  /// Shared Dio instance.
  ///
  /// Interceptor order matters: auth header first, then field decryption, then
  /// error normalisation.
  @lazySingleton
  Dio gxkDio(
    GxkApiConfig config,
    FieldCipher cipher,
    AuthTokenStore tokenStore,
  ) {
    final Dio dio = Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.receiveTimeout,
        headers: const <String, Object>{'Accept': 'application/json'},
        responseType: ResponseType.json,
      ),
    );
    dio.interceptors.addAll(<Interceptor>[
      AuthInterceptor(tokenStore),
      FieldDecryptInterceptor(cipher),
      const GxkErrorInterceptor(),
    ]);
    return dio;
  }

  @lazySingleton
  GameApi gameApi(Dio dio) => GameApi(dio);

  @lazySingleton
  AuthApi authApi(Dio dio) => AuthApi(dio);

  @lazySingleton
  CatalogApi catalogApi(Dio dio) => CatalogApi(dio);

  @lazySingleton
  InteractionApi interactionApi(Dio dio) => InteractionApi(dio);

  @lazySingleton
  ActivityApi activityApi(Dio dio) => ActivityApi(dio);

  @lazySingleton
  PayApi payApi(Dio dio) => PayApi(dio);

  @lazySingleton
  AdminApi adminApi(Dio dio) => AdminApi(dio);

  @lazySingleton
  CommunityApi communityApi(Dio dio) => CommunityApi(dio);
}
