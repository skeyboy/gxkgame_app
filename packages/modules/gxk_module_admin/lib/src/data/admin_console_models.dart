/// Favourite row shown on `/admin/favorites`.
class AdminFavoriteRow {
  const AdminFavoriteRow({
    required this.articleId,
    required this.title,
    required this.categoryName,
    required this.addedAt,
  });

  final String articleId;
  final String title;
  final String categoryName;
  final DateTime? addedAt;
}

/// Download-log row shown on `/admin/downloads`.
class AdminDownloadRow {
  const AdminDownloadRow({
    required this.articleId,
    required this.title,
    required this.userId,
    required this.downloadTime,
    required this.isMobile,
    required this.panType,
  });

  final String articleId;
  final String title;
  final String userId;
  final DateTime? downloadTime;
  final bool isMobile;
  final String panType;
}

/// Editable article form model used by `/admin/edit` and `/admin/edit/:id`.
class AdminArticleForm {
  AdminArticleForm({
    this.articleId = '',
    this.title = '',
    this.categoryName = '',
    this.imageUrl = '',
    this.code = '',
    this.realCode = '',
    this.downLink = '',
    this.downLinkKQ = '',
    this.downLinkXL = '',
    this.videoUrl = '',
    this.screenshots = '',
    this.versionIntro = '',
    this.contents = '',
    this.visible = true,
  });

  String articleId;
  String title;
  String categoryName;
  String imageUrl;
  String code;
  String realCode;
  String downLink;
  String downLinkKQ;
  String downLinkXL;
  String videoUrl;
  String screenshots;
  String versionIntro;
  String contents;
  bool visible;

  /// Payload accepted by `POST /game/save`.
  Map<String, dynamic> toPayload() => <String, dynamic>{
    'articleId': articleId,
    'title': title.trim(),
    'categoryName': categoryName.trim(),
    'imglink': imageUrl.trim(),
    'code': code.trim(),
    'realCode': realCode.trim(),
    'downLink': downLink.trim(),
    'downLinkKQ': downLinkKQ.trim(),
    'downLinkXL': downLinkXL.trim(),
    'videoUrl': videoUrl.trim(),
    'screenshots': screenshots.trim(),
    'versionIntro': versionIntro.trim(),
    'contents': contents.trim(),
    'visible': visible ? 1 : 0,
  };
}

/// Outcome of parsing a pasted cloud-drive link.
class AdminPanLinkParseResult {
  const AdminPanLinkParseResult({required this.link, required this.extractCode});

  final String link;
  final String extractCode;

  bool get isValid => link.isNotEmpty;
}
