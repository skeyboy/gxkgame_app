import 'package:gxk_contracts/gxk_contracts.dart';
import 'package:gxk_core/gxk_core.dart';
import './admin_console_models.dart';
import './admin_mapper.dart';
import './admin_remote_source.dart';
import 'package:gxk_network/gxk_network.dart';
import 'package:injectable/injectable.dart';

/// Module-local console operations beyond the shared [AdminRepository] contract:
/// favourite / download logs, article form hydration and pan-link resolution.
@Singleton()
class AdminConsoleService {
  AdminConsoleService(this._source);

  final AdminRemoteSource _source;

  Future<List<AdminFavoriteRow>> fetchFavorites({String? keyword}) async {
    try {
      final FavoriteListEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchFavList(page: 1, pageSize: 20),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取收藏记录失败');
      final String query = adminText(keyword)?.toLowerCase() ?? '';
      return dto.data
          .map(
            (FavoriteItemDto e) => AdminFavoriteRow(
              articleId: e.articleId,
              title: e.title,
              categoryName: e.categoryName ?? '',
              addedAt: parseGxkDate(e.addTime ?? e.createdAt),
            ),
          )
          .where(
            (AdminFavoriteRow e) =>
                query.isEmpty ||
                e.title.toLowerCase().contains(query) ||
                e.articleId.toLowerCase().contains(query) ||
                e.categoryName.toLowerCase().contains(query),
          )
          .toList(growable: false);
    } on AppFailure {
      return const <AdminFavoriteRow>[];
    }
  }

  Future<List<AdminDownloadRow>> fetchDownloads({String? keyword}) async {
    try {
      final AdminPatchEnvelopeDto dto = await guardGxkApi(
        () => _source.adminAction('downList', 'list', <String, dynamic>{}),
      );
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取下载记录失败');
      final String query = adminText(keyword)?.toLowerCase() ?? '';
      return adminParseDtoList<Map<String, dynamic>>(
            dto.data?.data,
            (Map<String, dynamic> json) => json,
          )
          .map(_mapDownloadRow)
          .where(
            (AdminDownloadRow e) =>
                query.isEmpty ||
                e.title.toLowerCase().contains(query) ||
                e.articleId.toLowerCase().contains(query) ||
                e.userId.toLowerCase().contains(query),
          )
          .toList(growable: false);
    } on AppFailure {
      return const <AdminDownloadRow>[];
    }
  }

  AdminDownloadRow _mapDownloadRow(Map<String, dynamic> json) {
    final String downloadType =
        (json['downloadType'] ?? json['panType'] ?? json['type'])?.toString() ?? '';
    final Object? mobile = json['isMobile'] ?? json['mobile'] ?? json['isMobileDevice'];
    final Object? rawId = json['userId'] ?? json['user_id'] ?? json['uid'];
    return AdminDownloadRow(
      articleId: (json['articleId'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? json['articleTitle'] ?? '').toString(),
      userId: rawId?.toString() ?? '',
      downloadTime: parseGxkDate(
        (json['downloadTime'] ?? json['addTime'] ?? json['createdAt'])?.toString(),
      ),
      isMobile: adminParseBool(mobile),
      panType: downloadType,
    );
  }

  /// Loads an existing article into the edit form; returns a blank form when
  /// [articleId] is empty or the remote call fails.
  Future<AdminArticleForm> fetchArticleForm(String? articleId) async {
    final String id = adminText(articleId) ?? '';
    if (id.isEmpty) return AdminArticleForm();
    try {
      final GameDetailEnvelopeDto dto = await guardGxkApi(() => _source.fetchGameDetailPlain(id));
      if (dto.code != 0) throw mapAdminFailure(dto.code, dto.message, '获取文章失败');
      final GameDetailDto? detail = dto.data;
      if (detail == null) return AdminArticleForm(articleId: id);
      return AdminArticleForm(
        articleId: detail.articleId.isNotEmpty ? detail.articleId : id,
        title: detail.title,
        categoryName: detail.categoryName ?? '',
        imageUrl: detail.imglink ?? '',
        code: detail.code ?? '',
        realCode: detail.realCode ?? '',
        downLink: detail.downLink ?? '',
        downLinkKQ: detail.downLinkKQ ?? '',
        downLinkXL: detail.downLinkXL ?? '',
        contents: detail.contents ?? detail.content ?? '',
        visible: (detail.visible ?? '1').toString() != '0',
      );
    } on AppFailure {
      return AdminArticleForm(articleId: id);
    }
  }

  /// Parses a pasted pan-link / share text using `GET /Game/fetchPanLink`,
  /// falling back to local regex extraction when the remote call fails.
  Future<AdminPanLinkParseResult> resolvePanLink(String raw, {String? articleId}) async {
    final String input = raw.trim();
    if (input.isEmpty) return const AdminPanLinkParseResult(link: '', extractCode: '');
    try {
      final FetchLinkEnvelopeDto dto = await guardGxkApi(
        () => _source.fetchPanLink(url: input, articleId: articleId),
      );
      if (dto.code == 0 && dto.resolvedLink != null) {
        return AdminPanLinkParseResult(
          link: dto.resolvedLink!.trim(),
          extractCode: extractPanCode(input),
        );
      }
    } on AppFailure {
      // Degrade to local parsing so the editor stays usable offline.
    }
    final String? url = _extractFirstUrl(input);
    return AdminPanLinkParseResult(link: url ?? input, extractCode: extractPanCode(input));
  }

  /// Extracts common Chinese cloud-drive share codes (`提取码: abcd`, `?pwd=abcd`).
  static String extractPanCode(String text) {
    final RegExpMatch? labeled = RegExp(
      r'(?:提取码|密码|pwd|code)\s*[:：=]?\s*([A-Za-z0-9]{4,8})',
      caseSensitive: false,
    ).firstMatch(text);
    if (labeled != null) return labeled.group(1) ?? '';
    final RegExpMatch? query = RegExp(r'[?&]pwd=([A-Za-z0-9]{4,8})').firstMatch(text);
    return query?.group(1) ?? '';
  }

  /// Picks the first `http(s)://` URL from a pasted share message.
  static String? _extractFirstUrl(String text) =>
      RegExp(r'https?://[^\s\u4e00-\u9fff]+').firstMatch(text)?.group(0);

  /// Best-effort cover image selection from a semicolon/newline separated list.
  static String pickMainImage(String raw) {
    for (final String part in raw.split(RegExp(r'[;\n,|]'))) {
      final String trimmed = part.trim();
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) return trimmed;
    }
    return '';
  }
}
