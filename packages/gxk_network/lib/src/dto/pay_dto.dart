import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';

part 'pay_dto.freezed.dart';
part 'pay_dto.g.dart';

/// Body for `POST /WechatPay/member/create` and `/WechatPay/game/create`.
@freezed
abstract class CreateOrderRequestDto with _$CreateOrderRequestDto {
  const factory CreateOrderRequestDto({
    String? memberPlanId,
    String? description,
    int? totalFeeFen,
    String? articleId,
  }) = _CreateOrderRequestDto;

  factory CreateOrderRequestDto.fromJson(Map<String, dynamic> json) =>
      _$CreateOrderRequestDtoFromJson(json);
}

/// Body for `POST /WechatPay/status`.
@freezed
abstract class OrderStatusRequestDto with _$OrderStatusRequestDto {
  const factory OrderStatusRequestDto({required String outTradeNo}) =
      _OrderStatusRequestDto;

  factory OrderStatusRequestDto.fromJson(Map<String, dynamic> json) =>
      _$OrderStatusRequestDtoFromJson(json);
}

/// Envelope of single-order endpoints (`member/create`, `game/create`, `status`).
@freezed
abstract class PaymentOrderEnvelopeDto with _$PaymentOrderEnvelopeDto {
  const factory PaymentOrderEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    PaymentOrderDto? data,
  }) = _PaymentOrderEnvelopeDto;

  factory PaymentOrderEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$PaymentOrderEnvelopeDtoFromJson(json);
}

/// Envelope of `GET /WechatPay/paidList`.
@freezed
abstract class PaidListEnvelopeDto with _$PaidListEnvelopeDto {
  const factory PaidListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: paymentOrderListFromJson)
    @Default(<PaymentOrderDto>[])
    List<PaymentOrderDto> data,
    @Default(1) int currentPage,
    @Default(20) int pageSize,
    @Default(0) int totalCount,
    @Default(0) int totalPages,
  }) = _PaidListEnvelopeDto;

  factory PaidListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$PaidListEnvelopeDtoFromJson(json);
}

List<PaymentOrderDto> paymentOrderListFromJson(Object? value) =>
    parseDtoList<PaymentOrderDto>(value, PaymentOrderDto.fromJson);

/// Payment order; tolerates `orderId`/`outTradeNo`, `payUrl`/`codeUrl`/`qrCode`.
@freezed
abstract class PaymentOrderDto with _$PaymentOrderDto {
  const factory PaymentOrderDto({
    String? orderId,
    String? outTradeNo,
    String? orderNo,
    String? type,
    String? orderType,
    String? articleTitle,
    String? articleId,
    Object? amount,
    Object? totalFee,
    String? status,
    String? payUrl,
    String? codeUrl,
    String? qrCode,
    String? createdAt,
    String? paidAt,
  }) = _PaymentOrderDto;

  const PaymentOrderDto._();

  String get resolvedOrderId => orderId ?? outTradeNo ?? orderNo ?? '';

  double get resolvedAmount => parseDouble(
    amount ?? (totalFee != null ? parseDouble(totalFee) / 100 : null),
  );

  String get resolvedQrCode => qrCode ?? codeUrl ?? payUrl ?? '';

  factory PaymentOrderDto.fromJson(Map<String, dynamic> json) =>
      _$PaymentOrderDtoFromJson(json);
}

/// Envelope of `GET /Game/box-download-links`.
@freezed
abstract class BoxDownloadLinksEnvelopeDto with _$BoxDownloadLinksEnvelopeDto {
  const factory BoxDownloadLinksEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: parseStringList) @Default(<String>[]) List<String> data,
  }) = _BoxDownloadLinksEnvelopeDto;

  factory BoxDownloadLinksEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$BoxDownloadLinksEnvelopeDtoFromJson(json);
}
