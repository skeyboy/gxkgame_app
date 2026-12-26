final RegExp _lineBreaks = RegExp(
  r'<br\s*/?>|</div>|</p>|</h[1-6]>|</li>|</tr>',
  caseSensitive: false,
);
final RegExp _tags = RegExp(r'<[^>]+>');
final RegExp _multiBlankLines = RegExp(r'\n{3,}');

/// Converts the HTML `contents` field of a game detail into readable plain
/// text (no WebView dependency). Keeps paragraph breaks and decodes the few
/// entities the server emits.
String stripHtmlToText(String html) {
  if (html.trim().isEmpty) return '';
  final String text = html
      .replaceAll(_lineBreaks, '\n')
      .replaceAll(_tags, '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(_multiBlankLines, '\n\n');
  return text
      .split('\n')
      .map((String line) => line.trim())
      .join('\n')
      .trim();
}

/// `yyyy-MM-dd` formatter for publish dates.
String formatGxkDate(DateTime? date) {
  if (date == null) return '-';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}
