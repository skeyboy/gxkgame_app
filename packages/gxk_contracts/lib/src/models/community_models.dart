import 'package:freezed_annotation/freezed_annotation.dart';

part 'community_models.freezed.dart';

/// Visitor / member message posted in the community or on a game detail page.
@freezed
abstract class CommunityNote with _$CommunityNote {
  const factory CommunityNote({
    required String noteId,
    required String content,
    @Default(false) bool isTop,
    DateTime? createTime,
    String? userId,
    @Default(1) int type,
    @Default(false) bool isMember,
    @Default(false) bool isPermanent,
    String? reply,
  }) = _CommunityNote;
}

/// Feedback / suggestion entry submitted by users.
@freezed
abstract class FeedbackItem with _$FeedbackItem {
  const factory FeedbackItem({
    required String id,
    required String content,
    DateTime? createTime,
  }) = _FeedbackItem;
}
