import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_topic_dto.freezed.dart';
part 'game_topic_dto.g.dart';

/// Envelope of `GET /Game/topicList` (plaintext, no field encryption).
@freezed
abstract class GameTopicListEnvelopeDto with _$GameTopicListEnvelopeDto {
  const factory GameTopicListEnvelopeDto({
    @Default(0) int code,
    @Default('') String message,
    @Default(<GameTopicDto>[]) List<GameTopicDto> data,
  }) = _GameTopicListEnvelopeDto;

  factory GameTopicListEnvelopeDto.fromJson(Map<String, dynamic> json) =>
      _$GameTopicListEnvelopeDtoFromJson(json);
}

@freezed
abstract class GameTopicDto with _$GameTopicDto {
  const factory GameTopicDto({
    @Default('') String topicKey,
    @Default('') String topicName,
    @Default(0) int sort,
    @Default(0) int articleCount,
  }) = _GameTopicDto;

  factory GameTopicDto.fromJson(Map<String, dynamic> json) => _$GameTopicDtoFromJson(json);
}
