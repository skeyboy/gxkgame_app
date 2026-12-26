/// Date parsers for the mixed formats returned by gxkgame.com.

final RegExp _slashDate = RegExp(
  r'^(\d{1,2})/(\d{1,2})/(\d{4})(?:\s+(\d{1,2}):(\d{2})(?::(\d{2}))?)?$',
);
final RegExp _longDate = RegExp(r'^[A-Za-z]+,\s+([A-Za-z]+)\s+(\d{1,2}),\s*(\d{4})$');

const Map<String, int> _months = <String, int>{
  'january': 1,
  'february': 2,
  'march': 3,
  'april': 4,
  'may': 5,
  'june': 6,
  'july': 7,
  'august': 8,
  'september': 9,
  'october': 10,
  'november': 11,
  'december': 12,
};

/// Parses the date formats returned by gxkgame.com after field decryption:
///
/// * ISO-8601 (`2026-11-29T22:58:48`) — plaintext routes
/// * `M/d/yyyy H:mm:ss` (`06/11/2027 16:22:04`, `12/24/2026 20:25:26`) — lists/notes
/// * `Weekday, Month d, yyyy` (`Sunday, November 29, 2026`) — encrypted detail route
///
/// Returns `null` for empty or unrecognised input.
DateTime? parseGxkDate(String? raw) {
  if (raw == null) return null;
  final String s = raw.trim();
  if (s.isEmpty) return null;

  final DateTime? iso = DateTime.tryParse(s);
  if (iso != null) return iso;

  final RegExpMatch? slash = _slashDate.firstMatch(s);
  if (slash != null) {
    return DateTime(
      int.parse(slash.group(3)!),
      int.parse(slash.group(1)!),
      int.parse(slash.group(2)!),
      int.parse(slash.group(4) ?? '0'),
      int.parse(slash.group(5) ?? '0'),
      int.parse(slash.group(6) ?? '0'),
    );
  }

  final RegExpMatch? long = _longDate.firstMatch(s);
  if (long != null) {
    final int? month = _months[long.group(1)!.toLowerCase()];
    if (month != null) {
      return DateTime(int.parse(long.group(3)!), month, int.parse(long.group(2)!));
    }
  }
  return null;
}
