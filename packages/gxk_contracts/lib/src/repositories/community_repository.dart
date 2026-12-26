import '../models/catalog_models.dart';
import '../models/community_models.dart';

/// Community messages and FAQ contract.
abstract interface class CommunityRepository {
  /// `GET /game/noteList`.
  Future<List<CommunityNote>> fetchNotes({
    int page = 1,
    int pageSize = 20,
    int type = 1,
  });

  /// `POST /game/saveNote`.
  Future<void> postNote(String content, {int type = 1});

  /// Frequently asked questions.
  Future<List<FaqItem>> fetchFaqs();
}
