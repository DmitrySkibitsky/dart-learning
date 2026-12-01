/// Exercise 2a: the number of Unicode code points (runes) in [s].
///
/// `'😀'` is one, although its `length` is 2.
int runeCount(String s) => s.runes.length;

/// Exercise 2b: [s] with its code points in reverse order.
///
/// A character outside the Basic Multilingual Plane (an emoji) must stay intact:
/// `'ab😀'` gives `'😀ba'`.
String reverseRunes(String s) =>
    String.fromCharCodes(s.runes.toList().reversed);

/// Exercise 2c: [s] cut to at most [maxRunes] code points.
///
/// A string that fits is returned unchanged. A longer one keeps its first `maxRunes - 1`
/// code points and gets `…` (U+2026, one code point) at the end, so the result is exactly
/// [maxRunes] code points long. Never splits a surrogate pair. [maxRunes] is at least 1.
String truncate(String s, int maxRunes) {
  assert(maxRunes >= 1, 'maxRunes must be at least 1, got $maxRunes');
  final runes = s.runes.toList();
  if (runes.length <= maxRunes) return s;
  return '${String.fromCharCodes(runes.take(maxRunes - 1))}…';
}
