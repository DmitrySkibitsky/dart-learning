/// Exercise 4a: a validated, normalized e-mail address that costs nothing at run time.
///
/// - The only way to create one is the [Email] factory: it trims, lower-cases and checks
///   that there is exactly one `@` with something on both sides, else throws a
///   [FormatException]. The representation constructor stays private.
/// - [local] is the part before `@`, [domain] the part after.
/// - An [Email] is not a [String] for the type checker: a function taking an [Email]
///   rejects a plain string at compile time. At run time it *is* the string.
extension type Email._(String value) {
  factory Email(String raw) =>
      throw UnimplementedError('lesson 10, exercise 4');

  String get local => throw UnimplementedError('lesson 10, exercise 4');

  String get domain => throw UnimplementedError('lesson 10, exercise 4');
}

/// Exercise 4b: a distance in meters. Adding [Meters] gives [Meters]; adding a bare number
/// does not compile, because the extension type exposes only what it declares.
extension type const Meters(double value) {
  Meters operator +(Meters other) =>
      throw UnimplementedError('lesson 10, exercise 4');

  Meters operator *(double factor) =>
      throw UnimplementedError('lesson 10, exercise 4');

  double get kilometers => throw UnimplementedError('lesson 10, exercise 4');

  /// `1500.0 m`, one decimal.
  String format() => throw UnimplementedError('lesson 10, exercise 4');
}
