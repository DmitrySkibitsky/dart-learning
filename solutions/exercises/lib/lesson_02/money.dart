// Exercise 3: money as an int number of cents, never a double.

/// Formats [cents] as units and two-digit cents: `1234` is `'12.34'`, `-5` is `'-0.05'`,
/// `100000000` is `'1000000.00'`.
String formatCents(int cents) {
  final sign = cents < 0 ? '-' : '';
  // Split the magnitude, so `~/` and `%` never see a negative operand.
  final magnitude = cents.abs();
  final units = magnitude ~/ 100;
  final rest = (magnitude % 100).toString().padLeft(2, '0');
  return '$sign$units.$rest';
}

/// Parses `'12.34'`, `'12.3'`, `'12'`, `'-0.05'` into cents (`1234`, `1230`, `1200`, `-5`).
///
/// Uses no `double` at all: `double.parse('0.29') * 100` is `28.999999999999996`.
/// Throws a [FormatException] for anything else: more than two digits after the point, no
/// digits, letters, an empty string.
int parseCents(String text) {
  final negative = text.startsWith('-');
  final body = negative ? text.substring(1) : text;
  final parts = body.split('.');
  if (parts.length > 2) throw FormatException('more than one point', text);
  final unitsText = parts[0];
  final centsText = parts.length == 2 ? parts[1] : '';
  if (unitsText.isEmpty || !_isDigits(unitsText)) {
    throw FormatException('expected digits before the point', text);
  }
  if (parts.length == 2 && (centsText.isEmpty || centsText.length > 2)) {
    throw FormatException('expected one or two digits after the point', text);
  }
  if (!_isDigits(centsText)) throw FormatException('expected digits', text);
  final cents =
      int.parse(unitsText) * 100 + int.parse(centsText.padRight(2, '0'));
  return negative ? -cents : cents;
}

// int.parse alone would accept a sign or surrounding whitespace.
bool _isDigits(String s) {
  for (final unit in s.codeUnits) {
    if (unit < 0x30 || unit > 0x39) return false;
  }
  return true;
}

/// Splits [totalCents] (zero or more) into [parts] (one or more) shares that add up to
/// exactly [totalCents] and differ by at most one cent; the larger shares come first.
///
/// `splitCents(1000, 3)` is `[334, 333, 333]`.
List<int> splitCents(int totalCents, int parts) {
  assert(totalCents >= 0, 'totalCents must not be negative, got $totalCents');
  assert(parts >= 1, 'parts must be at least 1, got $parts');
  final base = totalCents ~/ parts;
  final extra = totalCents % parts;
  return [for (var i = 0; i < parts; i++) i < extra ? base + 1 : base];
}
