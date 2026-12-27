import 'param_codec.dart';

/// Where a route parameter is carried in the URL.
enum ParamLocation { path, query }

/// Declaration of one route parameter: name, location, codec and optionality.
final class RouteParamSpec<T> {
  const RouteParamSpec({
    required this.name,
    required this.location,
    required this.codec,
    this.isRequired = false,
    this.defaultValue,
  });

  final String name;
  final ParamLocation location;
  final ParamCodec<T> codec;
  final bool isRequired;
  final T? defaultValue;

  T decode(String raw) => codec.decode(raw);

  T decodeAll(Iterable<String> rawValues) => codec.decodeAll(rawValues);

  String encode(Object? value) => codec.encode(value as T);
}

/// Strongly typed argument bag handed to a [RouteInvoker].
///
/// Values are decoded through their [ParamCodec] before they land here, so
/// [get] performs a final runtime type check instead of passing raw strings
/// around.
final class RouteArgs {
  RouteArgs(Map<String, Object?> values) : _values = Map<String, Object?>.unmodifiable(values);

  final Map<String, Object?> _values;

  T get<T>(String name) {
    if (!_values.containsKey(name)) {
      throw StateError('Missing route argument "$name"');
    }
    final Object? value = _values[name];
    if (value is T) return value;
    throw StateError(
      'Route argument "$name" has type ${value.runtimeType}, expected $T',
    );
  }

  T? getOrNull<T>(String name) {
    final Object? value = _values[name];
    return value is T ? value : null;
  }

  bool has(String name) => _values.containsKey(name);

  Map<String, Object?> toMap() => _values;

  @override
  String toString() => 'RouteArgs($_values)';
}
