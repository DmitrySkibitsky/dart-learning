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

  const IntRange(this.start, this.end);

  /// The range holding only [value].
  factory IntRange.single(int value) =>
      throw UnimplementedError('lesson 08, exercise 5');

  /// Parses `[start, end)`.
  factory IntRange.parse(String text) =>
      throw UnimplementedError('lesson 08, exercise 5');

  /// The canonical empty range.
  static IntRange get empty =>
      throw UnimplementedError('lesson 08, exercise 5');

  int get length => throw UnimplementedError('lesson 08, exercise 5');

  bool get isEmpty => throw UnimplementedError('lesson 08, exercise 5');

  bool contains(int value) => throw UnimplementedError('lesson 08, exercise 5');

  /// The values in both ranges.
  IntRange intersect(IntRange other) =>
      throw UnimplementedError('lesson 08, exercise 5');

  @override
  String toString() => throw UnimplementedError('lesson 08, exercise 5');
}
