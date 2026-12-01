/// Exercise 5: design an immutable half-open range of integers, `[start, end)`.
///
/// The public surface is fixed by the tests; how you build it is your design. Requirements:
///
/// - Immutable: no setters, every field `final`, usable in `const` expressions.
/// - The main constructor rejects `start > end` with an `assert` (it must stay `const`).
/// - [IntRange.single] is `[value, value + 1)` and [IntRange.parse] reads `[2, 5)` (spaces
///   around the numbers allowed); neither repeats the main constructor's check: one is a
///   redirecting constructor, the other a factory. [IntRange.parse] throws a
///   [FormatException] for anything else, and for `start > end`, also in a release build.
/// - [empty] is the single canonical empty range `[0, 0)`: the very same instance as any
///   `const IntRange(0, 0)` in the program.
/// - [length], [isEmpty], [contains] and [intersect]; [intersect] of ranges that do not
///   overlap is [empty].
/// - [toString] gives `[2, 5)`.
class IntRange {
  final int start;
  final int end;

  const IntRange(this.start, this.end)
    : assert(start <= end, 'start ($start) must not exceed end ($end)');

  /// The range holding only [value].
  const IntRange.single(int value) : this(value, value + 1);

  /// Parses `[start, end)`.
  factory IntRange.parse(String text) {
    final match = _pattern.firstMatch(text);
    if (match == null) throw FormatException('expected [start, end)', text);
    final start = int.parse(match[1]!);
    final end = int.parse(match[2]!);
    // An assert would vanish in a release build, and text comes from outside the program.
    if (start > end) throw FormatException('start exceeds end', text);
    return IntRange(start, end);
  }

  static final RegExp _pattern = RegExp(r'^\[\s*(-?\d+)\s*,\s*(-?\d+)\s*\)$');

  /// The canonical empty range.
  static const IntRange empty = IntRange(0, 0);

  int get length => end - start;

  bool get isEmpty => start == end;

  bool contains(int value) => value >= start && value < end;

  /// The values in both ranges.
  IntRange intersect(IntRange other) {
    final from = start > other.start ? start : other.start;
    final to = end < other.end ? end : other.end;
    return from < to ? IntRange(from, to) : empty;
  }

  @override
  String toString() => '[$start, $end)';
}
