/// Exercise 4a: a validated, normalized e-mail address that costs nothing at run time.
///
/// - The only way to create one is the [Email] factory: it trims, lower-cases and checks
///   that there is exactly one `@` with something on both sides, else throws a
///   [FormatException]. The representation constructor stays private.
/// - [local] is the part before `@`, [domain] the part after.
/// - An [Email] is not a [String] for the type checker: a function taking an [Email]
///   rejects a plain string at compile time. At run time it *is* the string.
extension type Email._(String value) {
  factory Email(String raw) {
    final normalized = raw.trim().toLowerCase();
    final at = normalized.indexOf('@');
    if (at <= 0 ||
        at == normalized.length - 1 ||
        normalized.indexOf('@', at + 1) != -1) {
      throw FormatException('not an e-mail address', raw);
    }
    return Email._(normalized);
  }

  String get local => value.substring(0, value.indexOf('@'));

  String get domain => value.substring(value.indexOf('@') + 1);
}

/// Exercise 4b: a distance in meters. Adding [Meters] gives [Meters]; adding a bare number
/// does not compile, because the extension type exposes only what it declares.
extension type const Meters(double value) {
  Meters operator +(Meters other) => Meters(value + other.value);

  Meters operator *(double factor) => Meters(value * factor);

  double get kilometers => value / 1000;

  /// `1500.0 m`, one decimal.
  String format() => '${value.toStringAsFixed(1)} m';
}
