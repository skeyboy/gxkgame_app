import 'package:dio/dio.dart';
import 'package:gxk_network/src/dto/pay_dto.dart';
import 'package:retrofit/retrofit.dart';

part 'pay_api.g.dart';

/// WeChat Pay order endpoints and game-box download links.
@RestApi()
abstract class PayApi {
  factory PayApi(Dio dio, {String? baseUrl}) = _PayApi;

  /// `POST /WechatPay/member/create`.
  @POST('/WechatPay/member/create')
  Future<PaymentOrderEnvelopeDto> createMemberOrder(
    @Body() CreateOrderRequestDto body,
  );

  /// `POST /WechatPay/game/create`.
  @POST('/WechatPay/game/create')
  Future<PaymentOrderEnvelopeDto> createGameOrder(
    @Body() CreateOrderRequestDto body,
  );

  /// `POST /WechatPay/status` — poll by `outTradeNo`.
  @POST('/WechatPay/status')
  Future<PaymentOrderEnvelopeDto> queryStatus(
    @Body() OrderStatusRequestDto body,
  );

  /// `GET /WechatPay/paidList`.
  @GET('/WechatPay/paidList')
  Future<PaidListEnvelopeDto> fetchPaidList({
    @Query('page') int? page,
    @Query('keyword') String? keyword,
    @Query('orderType') String? orderType,
    @Query('userId') String? userId,
    @Query('startDate') String? startDate,
    @Query('endDate') String? endDate,
  });

  /// `GET /Game/box-download-links`.
  @GET('/Game/box-download-links')
  Future<BoxDownloadLinksEnvelopeDto> fetchBoxDownloadLinks();
}
