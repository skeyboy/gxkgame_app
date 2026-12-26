import 'package:freezed_annotation/freezed_annotation.dart';

part 'today_count_dto.freezed.dart';
part 'today_count_dto.g.dart';

/// Envelope of `GET /game/todayCount` (plaintext).
@freezed
abstract class TodayCountEnvelopeDto with _$TodayCountEnvelopeDto {
  const factory TodayCountEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    TodayCountDto? data,
  }) = _TodayCountEnvelopeDto;

  factory TodayCountEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$TodayCountEnvelopeDtoFromJson(json);
}

@freezed
abstract class TodayCountDto with _$TodayCountDto {
  const factory TodayCountDto({
    String? date,
    @Default(0) int articleInfoCount,
    @Default(0) int articleInfoAppCount,
    @Default(0) int softwareArticleCount,
    @Default(0) int totalCount,
  }) = _TodayCountDto;

  factory TodayCountDto.fromJson(Map<String, dynamic> json) => _$TodayCountDtoFromJson(json);
}
