// Exercise 3: money as an int number of cents, never a double.

/// Formats [cents] as units and two-digit cents: `1234` is `'12.34'`, `-5` is `'-0.05'`,
/// `100000000` is `'1000000.00'`.
String formatCents(int cents) {
  throw UnimplementedError('lesson 02, exercise 3');
}

/// Parses `'12.34'`, `'12.3'`, `'12'`, `'-0.05'` into cents (`1234`, `1230`, `1200`, `-5`).
///
/// Uses no `double` at all: `double.parse('0.29') * 100` is `28.999999999999996`.
/// Throws a [FormatException] for anything else: more than two digits after the point, no
/// digits, letters, an empty string.
int parseCents(String text) {
  throw UnimplementedError('lesson 02, exercise 3');
}

/// Splits [totalCents] (zero or more) into [parts] (one or more) shares that add up to
/// exactly [totalCents] and differ by at most one cent; the larger shares come first.
///
/// `splitCents(1000, 3)` is `[334, 333, 333]`.
List<int> splitCents(int totalCents, int parts) {
  throw UnimplementedError('lesson 02, exercise 3');
}
