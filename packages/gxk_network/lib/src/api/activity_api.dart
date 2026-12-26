import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/activity_dto.dart';
import 'package:gxk_network/src/dto/auth_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'activity_api.g.dart';

/// User activity endpoints (check-in, lotteries, activation codes, users and
/// statistics). All of them require a bearer token.
@RestApi()
abstract class ActivityApi {
  factory ActivityApi(Dio dio, {String? baseUrl}) = _ActivityApi;

  /// `GET /UserActivity/points-info`.
  @GET('/UserActivity/points-info')
  Future<PointsInfoEnvelopeDto> fetchPointsInfo();

  /// `POST /UserActivity/checkin`.
  @POST('/UserActivity/checkin')
  Future<ActivityResultEnvelopeDto> checkin();

  /// `POST /UserActivity/lottery`.
  @POST('/UserActivity/lottery')
  Future<ActivityResultEnvelopeDto> lottery();

  /// `POST /UserActivity/limited-time-lottery`.
  @POST('/UserActivity/limited-time-lottery')
  Future<ActivityResultEnvelopeDto> limitedTimeLottery();

  /// `POST /UserActivity/redeem-code`.
  @POST('/UserActivity/redeem-code')
  Future<ActivityResultEnvelopeDto> redeemCode(
    @Body() RedeemCodeRequestDto body,
  );

  /// `GET /UserActivity/activation-codes`.
  @GET('/UserActivity/activation-codes')
  Future<ActivationCodeEnvelopeDto> fetchActivationCodes({
    @Query('keyword') String? keyword,
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `POST /UserActivity/generate-codes`.
  @POST('/UserActivity/generate-codes')
  Future<ActivationCodeEnvelopeDto> generateCodes(
    @Body() GenerateCodesRequestDto body,
  );

  /// `GET /UserActivity/users`.
  @GET('/UserActivity/users')
  Future<ActivityUsersEnvelopeDto> fetchUsers({
    @Query('keyword') String? keyword,
    @Query('page') int? page,
    @Query('pageSize') int? pageSize,
  });

  /// `GET /UserActivity/statistics`.
  @GET('/UserActivity/statistics')
  Future<ActivityStatisticsEnvelopeDto> fetchStatistics({
    @Query('days') int? days,
  });
}
