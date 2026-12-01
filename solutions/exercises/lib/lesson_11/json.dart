/// Exercise 4: design a closed JSON value type.
///
/// [Json] is sealed: the six kinds below are all there is, and code anywhere can `switch`
/// over a [Json] exhaustively. The test file does exactly that from another library.
///
/// Your design decisions:
/// - which modifier each kind gets, so that nobody outside this library can add a seventh
///   kind or a variant of a kind (look at what the test may and may not do);
/// - [Json.from] turns plain Dart values into [Json]: `null`, `bool`, `num`, `String`,
///   `List` (of convertible values) and `Map` with `String` keys. Anything else, including a
///   map with a non-`String` key, throws an [ArgumentError];
/// - [encode] writes compact JSON: no spaces, object keys in insertion order, strings in
///   double quotes with `"`, `\` and line breaks (`\n`) escaped as `\"`, `\\`, `\n`.
///   Numbers as Dart prints them (`1`, `1.5`).
///
/// Implement [encode] once, in [Json], with an exhaustive `switch` over `this`.
sealed class Json {
  const Json();

  factory Json.from(Object? value) => switch (value) {
    null => const JsonNull(),
    bool b => JsonBool(b),
    num n => JsonNumber(n),
    String s => JsonString(s),
    List<Object?> list => JsonArray([for (final item in list) Json.from(item)]),
    Map<Object?, Object?> map => JsonObject({
      for (final MapEntry(:key, :value) in map.entries)
        _stringKey(key): Json.from(value),
    }),
    _ => throw ArgumentError.value(value, 'value', 'not representable in JSON'),
  };

  String encode() => switch (this) {
    JsonNull() => 'null',
    JsonBool(:final value) => '$value',
    JsonNumber(:final value) => '$value',
    JsonString(:final value) => _quote(value),
    JsonArray(:final items) => '[${items.map((i) => i.encode()).join(',')}]',
    JsonObject(:final fields) =>
      '{${fields.entries.map((e) => '${_quote(e.key)}:${e.value.encode()}').join(',')}}',
  };

  static String _stringKey(Object? key) => key is String
      ? key
      : throw ArgumentError.value(key, 'key', 'JSON object keys are strings');

  static String _quote(String s) {
    final escaped = s
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"')
        .replaceAll('\n', r'\n');
    return '"$escaped"';
  }
}

// Final: a subclass of a kind elsewhere (say, a JsonString that encodes differently) would
// match `JsonString()` in every switch and silently break the closed set.
final class JsonNull extends Json {
  const JsonNull();
}

final class JsonBool extends Json {
  final bool value;
  const JsonBool(this.value);
}

final class JsonNumber extends Json {
  final num value;
  const JsonNumber(this.value);
}

final class JsonString extends Json {
  final String value;
  const JsonString(this.value);
}

final class JsonArray extends Json {
  final List<Json> items;
  const JsonArray(this.items);
}

final class JsonObject extends Json {
  final Map<String, Json> fields;
  const JsonObject(this.fields);
}
