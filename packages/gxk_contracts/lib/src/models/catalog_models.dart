import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog_models.freezed.dart';

/// Game category returned by `GET /game/game-types`.
@freezed
abstract class GameCategory with _$GameCategory {
  const factory GameCategory({
    required String categoryId,
    required String name,
    @Default(0) int count,
  }) = _GameCategory;
}

/// Curated topic (`GET /Game/topicList`).
@freezed
abstract class GameTopic with _$GameTopic {
  const factory GameTopic({
    required String topicKey,
    required String topicName,
    @Default(0) int sort,
    @Default(0) int articleCount,
  }) = _GameTopic;
}

/// External music site entry used by the music navigation page.
@freezed
abstract class MusicSite with _$MusicSite {
  const factory MusicSite({
    required String name,
    required String url,
    required String category,
    @Default('') String description,
  }) = _MusicSite;
}

/// Frequently asked question entry.
@freezed
abstract class FaqItem with _$FaqItem {
  const factory FaqItem({
    required String question,
    required String answer,
    @Default('') String category,
  }) = _FaqItem;
}

/// Home / discovery banner entry.
@freezed
abstract class BannerItem with _$BannerItem {
  const factory BannerItem({
    required String title,
    required String imageUrl,
    String? articleId,
    String? link,
  }) = _BannerItem;
}

/// Filter payload for `GET /Game/recommend`.
@freezed
abstract class RecommendQuery with _$RecommendQuery {
  const factory RecommendQuery({
    @Default(<String>[]) List<String> types,
    String? mood,
  }) = _RecommendQuery;
}
