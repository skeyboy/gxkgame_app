/// Tolerant parsers for endpoints whose exact response shape has not been
/// captured yet. All of them accept `null`, a bare JSON list, a paged object
/// (`list` / `items` / `data`), or a single-element object.
library;

/// Extracts a typed list from a JSON value that may be a list, a paged
/// envelope, or null.
List<T> parseDtoList<T>(
  Object? value,
  T Function(Map<String, dynamic> json) fromJson,
) {
  if (value == null) return <T>[];
  final Object? list = switch (value) {
    final List<dynamic> raw => raw,
    final Map<String, dynamic> map =>
      map['list'] ?? map['items'] ?? map['data'] ?? map['records'],
    _ => null,
  };
  if (list is! List) return <T>[];
  return list
      .whereType<Map<String, dynamic>>()
      .map(fromJson)
      .toList(growable: false);
}

/// Extracts a list of strings from a JSON list, a comma-separated string, or
/// an object containing `list` / `urls` / `links`.
List<String> parseStringList(Object? value) {
  if (value == null) return const <String>[];
  if (value is String) {
    return value
        .split(',')
        .map((String e) => e.trim())
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);
  }
  final Object? raw = switch (value) {
    final List<dynamic> list => list,
    final Map<String, dynamic> map =>
      map['list'] ?? map['urls'] ?? map['links'] ?? map['data'],
    _ => null,
  };
  if (raw is List) {
    return raw
        .map((Object? e) => e?.toString().trim() ?? '')
        .where((String e) => e.isNotEmpty)
        .toList(growable: false);
  }
  if (raw is Map<String, dynamic>) {
    return parseStringList(raw);
  }
  return const <String>[];
}

/// Extracts a list of ints from a JSON list or a paged object.
List<int> parseIntList(Object? value) =>
    parseStringList(value).map(parseInt).toList(growable: false);

/// Best-effort bool conversion for fields that arrive as bool, int or string.
bool parseBool(Object? value) => switch (value) {
  true => true,
  1 => true,
  '1' => true,
  'true' || 'True' || 'TRUE' => true,
  _ => false,
};

/// Best-effort int conversion for numeric fields that may arrive encrypted as
/// strings (already decrypted by `FieldDecryptInterceptor`).
int parseInt(Object? value) => switch (value) {
  final int n => n,
  final double d => d.toInt(),
  final String s => int.tryParse(s.trim()) ?? 0,
  _ => 0,
};

/// Best-effort double conversion for numeric fields.
double parseDouble(Object? value) => switch (value) {
  final num n => n.toDouble(),
  final String s => double.tryParse(s.trim()) ?? 0.0,
  _ => 0.0,
};
