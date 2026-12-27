/// Typed URL parameter codecs used by the route URL contract layer.
///
/// Codecs are pure Dart: they convert between the raw string found in a URL
/// (already percent-decoded by `Uri`) and a strongly typed value. Invalid
/// input must throw a [FormatException] so the registry can report
/// `paramTypeMismatch` instead of crashing the router.
abstract class ParamCodec<T> {
  const ParamCodec();

  T decode(String raw);

  /// Decodes all occurrences of one query key. The default joins them with
  /// `,` so existing codecs stay compatible; codecs whose values may contain
  /// the separator should override this to decode each occurrence directly.
  T decodeAll(Iterable<String> rawValues) => decode(rawValues.join(','));

  String encode(T value);
}

/// Identity codec for non-empty string identifiers and keywords.
final class StringParamCodec extends ParamCodec<String> {
  const StringParamCodec();

  @override
  String decode(String raw) => raw;

  @override
  String encode(String value) => value;
}

/// `int` codec (`42` ↔ `42`).
final class IntParamCodec extends ParamCodec<int> {
  const IntParamCodec();

  @override
  int decode(String raw) {
    final int? value = int.tryParse(raw);
    if (value == null) throw FormatException('Not an integer: "$raw"');
    return value;
  }

  @override
  String encode(int value) => value.toString();
}

/// Boolean codec accepting `true`/`false` and `1`/`0`.
final class BoolParamCodec extends ParamCodec<bool> {
  const BoolParamCodec();

  @override
  bool decode(String raw) {
    switch (raw.toLowerCase()) {
      case 'true':
      case '1':
        return true;
      case 'false':
      case '0':
        return false;
      default:
        throw FormatException('Not a boolean: "$raw"');
    }
  }

  @override
  String encode(bool value) => value ? 'true' : 'false';
}

/// Enum codec using [Enum.name] as the stable wire string.
final class EnumParamCodec<T extends Enum> extends ParamCodec<T> {
  const EnumParamCodec(this.values);

  final List<T> values;

  @override
  T decode(String raw) {
    for (final T value in values) {
      if (value.name == raw) return value;
    }
    throw FormatException('Unknown enum value: "$raw"');
  }

  @override
  String encode(T value) => value.name;
}

/// List codec for repeated query keys.
///
/// [decodeAll] (used by [RouteUrlRegistry] for repeated query parameters)
/// decodes each occurrence independently, so values containing [separator]
/// are preserved. [decode] still splits on [separator] for single-string
/// callers and canonical `buildUrl` round-trips.
final class ListParamCodec<T> extends ParamCodec<List<T>> {
  const ListParamCodec(this.element, {this.separator = ','});

  final ParamCodec<T> element;
  final String separator;

  @override
  List<T> decode(String raw) {
    if (raw.isEmpty) return const <Never>[];
    return raw.split(separator).map(element.decode).toList(growable: false);
  }

  @override
  List<T> decodeAll(Iterable<String> rawValues) {
    return rawValues.map(element.decode).toList(growable: false);
  }

  @override
  String encode(List<T> value) => value.map(element.encode).join(separator);
}
