/// Pure-Dart helpers for extracting gallery images and system requirements
/// from a game detail's `contentsHtml`.
library;

/// One titled group of `key: value` specification rows.
class GameSpecSection {
  const GameSpecSection({required this.title, required this.rows});

  final String title;
  final List<MapEntry<String, String>> rows;
}

final RegExp _imgTag = RegExp(r'<img\b[^>]*>', caseSensitive: false);
final RegExp _srcAttr = RegExp(
  r'''\bsrc\s*=\s*(?:["']([^"']+)["']|([^\s>]+))''',
  caseSensitive: false,
);
final RegExp _h2Section = RegExp(
  r'<h2\b[^>]*>(.*?)</h2>(.*?)(?=<h2\b|$)',
  caseSensitive: false,
  dotAll: true,
);
final RegExp _table = RegExp(r'<table\b[^>]*>(.*?)</table>', caseSensitive: false, dotAll: true);
final RegExp _tr = RegExp(r'<tr\b[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true);
final RegExp _cell = RegExp(r'<t[dh]\b[^>]*>(.*?)</t[dh]>', caseSensitive: false, dotAll: true);
final RegExp _lineBreaks = RegExp(
  r'<br\s*/?>|</div>|</p>|</h[1-6]>|</li>|</tr>',
  caseSensitive: false,
);
final RegExp _tags = RegExp(r'<[^>]+>');
final RegExp _specLine = RegExp(r'^([^:：]{2,24})[:：]\s*(.+)$');
final RegExp _specHeading = RegExp(r'^(最低配置|推荐配置|系统配置)\s*[:：]?$');

/// Decodes the HTML entities emitted by the game content editor.
String decodeHtmlEntities(String text) => text
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'");

/// Strips markup and decodes entities from an HTML fragment.
String stripHtmlTags(String html) => decodeHtmlEntities(html.replaceAll(_tags, '')).trim();

/// Extracts distinct `img` sources from [html] in document order.
List<String> extractHtmlImages(String html) {
  final Set<String> seen = <String>{};
  for (final Match tag in _imgTag.allMatches(html)) {
    final Match? src = _srcAttr.firstMatch(tag.group(0)!);
    if (src == null) continue;
    final String url = decodeHtmlEntities((src.group(1) ?? src.group(2) ?? '').trim());
    if (url.isEmpty || url.startsWith('data:')) continue;
    seen.add(url);
  }
  return seen.toList(growable: false);
}

/// Builds the detail gallery sources: cover first, then HTML images.
List<String> collectDetailImages(String html, {String? coverUrl}) {
  final List<String> images = <String>[];
  final String? cover = coverUrl?.trim();
  if (cover != null && cover.isNotEmpty) images.add(cover);
  for (final String url in extractHtmlImages(html)) {
    if (!images.contains(url)) images.add(url);
  }
  return images;
}

/// Parses `h2` + `table` blocks (and the editor's div-based "系统配置" lines)
/// into collapsible specification sections. Returns an empty list when absent.
List<GameSpecSection> parseSystemRequirements(String html) {
  final List<GameSpecSection> sections = <GameSpecSection>[];
  for (final Match match in _h2Section.allMatches(html)) {
    final String title = stripHtmlTags(match.group(1) ?? '');
    final Match? tableMatch = _table.firstMatch(match.group(2) ?? '');
    if (tableMatch == null) continue;
    final List<MapEntry<String, String>> rows = _parseTableRows(tableMatch.group(1) ?? '');
    if (rows.isEmpty) continue;
    sections.add(GameSpecSection(title: title.isEmpty ? '系统配置' : title, rows: rows));
  }
  if (sections.isEmpty) {
    for (final Match tableMatch in _table.allMatches(html)) {
      final List<MapEntry<String, String>> rows = _parseTableRows(tableMatch.group(1) ?? '');
      if (rows.isNotEmpty) sections.add(GameSpecSection(title: '系统配置', rows: rows));
    }
  }
  if (sections.isEmpty) sections.addAll(_parseDivSpecLines(html));
  return sections;
}

List<MapEntry<String, String>> _parseTableRows(String tableBody) {
  final List<MapEntry<String, String>> rows = <MapEntry<String, String>>[];
  for (final Match trMatch in _tr.allMatches(tableBody)) {
    final List<String> cells = _cell
        .allMatches(trMatch.group(1) ?? '')
        .map((Match m) => stripHtmlTags(m.group(1) ?? ''))
        .toList(growable: false);
    if (cells.length < 2) continue;
    final String key = cells.first;
    final String value = cells.skip(1).join(' / ').trim();
    if (key.isEmpty || value.isEmpty) continue;
    rows.add(MapEntry<String, String>(key, value));
  }
  return rows;
}

List<GameSpecSection> _parseDivSpecLines(String html) {
  final List<String> lines = decodeHtmlEntities(html.replaceAll(_lineBreaks, '\n'))
      .replaceAll(_tags, '')
      .split('\n')
      .map((String line) => line.trim())
      .where((String line) => line.isNotEmpty)
      .toList(growable: false);
  final int start = lines.indexWhere((String line) => line.contains('系统配置'));
  if (start < 0) return const <GameSpecSection>[];

  final List<GameSpecSection> sections = <GameSpecSection>[];
  String title = '系统配置';
  List<MapEntry<String, String>> rows = <MapEntry<String, String>>[];
  bool seenSpecLine = false;
  for (int i = start + 1; i < lines.length; i++) {
    final String line = lines[i];
    final Match? heading = _specHeading.firstMatch(line);
    if (heading != null) {
      if (rows.isNotEmpty) {
        sections.add(
          GameSpecSection(title: title, rows: List<MapEntry<String, String>>.from(rows)),
        );
        rows = <MapEntry<String, String>>[];
      }
      title = heading.group(1)!;
      continue;
    }
    final Match? spec = _specLine.firstMatch(line);
    if (spec == null) {
      if (seenSpecLine) break;
      continue;
    }
    final String key = spec.group(1)!.trim();
    final String value = spec.group(2)!.trim();
    if (key == '展开' || key == '收起') break;
    rows.add(MapEntry<String, String>(key, value));
    seenSpecLine = true;
  }
  if (rows.isNotEmpty) {
    sections.add(GameSpecSection(title: title, rows: List<MapEntry<String, String>>.from(rows)));
  }
  return sections;
}
