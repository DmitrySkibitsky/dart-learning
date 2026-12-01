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

  factory Json.from(Object? value) =>
      throw UnimplementedError('lesson 11, exercise 4');

  String encode() => throw UnimplementedError('lesson 11, exercise 4');
}

class JsonNull extends Json {
  const JsonNull();
}

class JsonBool extends Json {
  final bool value;
  const JsonBool(this.value);
}

class JsonNumber extends Json {
  final num value;
  const JsonNumber(this.value);
}

class JsonString extends Json {
  final String value;
  const JsonString(this.value);
}

class JsonArray extends Json {
  final List<Json> items;
  const JsonArray(this.items);
}

class JsonObject extends Json {
  final Map<String, Json> fields;
  const JsonObject(this.fields);
}
