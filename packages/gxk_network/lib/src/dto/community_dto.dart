import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:gxk_network/src/dto/dto_parsers.dart';

part 'community_dto.freezed.dart';
part 'community_dto.g.dart';

/// Body for the feedback barrage / suggestion endpoints.
///
/// Endpoint path is inferred from the Web client strings and must be verified
/// against a live capture (see `docs/04-desktop-mobile-module-plan.md` §5.1).
@freezed
abstract class FeedbackRequestDto with _$FeedbackRequestDto {
  const factory FeedbackRequestDto({
    required String content,
    @Default(1) int type,
  }) = _FeedbackRequestDto;

  factory FeedbackRequestDto.fromJson(Map<String, dynamic> json) =>
      _$FeedbackRequestDtoFromJson(json);
}

/// Envelope of the feedback list endpoint.
@freezed
abstract class FeedbackListEnvelopeDto with _$FeedbackListEnvelopeDto {
  const factory FeedbackListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @JsonKey(fromJson: feedbackListFromJson)
    @Default(<FeedbackDto>[])
    List<FeedbackDto> data,
  }) = _FeedbackListEnvelopeDto;

  factory FeedbackListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$FeedbackListEnvelopeDtoFromJson(json);
}

List<FeedbackDto> feedbackListFromJson(Object? value) =>
    parseDtoList<FeedbackDto>(value, FeedbackDto.fromJson);

@freezed
abstract class FeedbackDto with _$FeedbackDto {
  const factory FeedbackDto({
    @Default('') String id,
    @Default('') String content,
    String? createTime,
    int? type,
  }) = _FeedbackDto;

  factory FeedbackDto.fromJson(Map<String, dynamic> json) =>
      _$FeedbackDtoFromJson(json);
}
