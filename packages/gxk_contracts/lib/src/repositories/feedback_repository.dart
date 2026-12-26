import '../models/community_models.dart';

/// User feedback / suggestion barrage contract.
abstract interface class FeedbackRepository {
  Future<void> submitFeedback(String content);

  Future<List<FeedbackItem>> fetchFeedbacks();
}
