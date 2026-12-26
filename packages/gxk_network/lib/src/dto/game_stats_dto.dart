import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_stats_dto.freezed.dart';
part 'game_stats_dto.g.dart';

/// Envelope of `GET /game/sta` (today / yesterday / last-month download ranks).
@freezed
abstract class GameStatsEnvelopeDto with _$GameStatsEnvelopeDto {
  const factory GameStatsEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    GameStatsDto? data,
  }) = _GameStatsEnvelopeDto;

  factory GameStatsEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GameStatsEnvelopeDtoFromJson(json);
}

@freezed
abstract class GameStatsDto with _$GameStatsDto {
  const factory GameStatsDto({
    @Default(<HotGameDto>[]) List<HotGameDto> today,
    @Default(<HotGameDto>[]) List<HotGameDto> yesterday,
    @Default(<HotGameDto>[]) List<HotGameDto> lastMonth,
  }) = _GameStatsDto;

  factory GameStatsDto.fromJson(Map<String, dynamic> json) =>
      _$GameStatsDtoFromJson(json);
}

@freezed
abstract class HotGameDto with _$HotGameDto {
  const factory HotGameDto({
    @Default('') String articleId,
    @Default('') String title,
    /// Encrypted on the wire (`"5"`), decrypted by the interceptor.
    String? downloadCount,
  }) = _HotGameDto;

  factory HotGameDto.fromJson(Map<String, dynamic> json) => _$HotGameDtoFromJson(json);
}
