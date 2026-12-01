// Exercise 3: a generic class with a bound.

/// A closed range `[start, end]` of any comparable values: numbers, strings,
/// dates.
///
/// The bound is `Comparable<Object>` rather than `Comparable<T>`: `int` is a
/// `Comparable<num>`, not a `Comparable<int>`, so `Range<int>` would not
/// satisfy the stricter bound.
class Range<T extends Comparable<Object>> {
  /// Throws an [ArgumentError] when [start] is after [end].
  Range(this.start, this.end) {
    throw UnimplementedError('lesson 13, exercise 3');
  }

  final T start;
  final T end;

  /// Whether [value] lies within the range, ends included.
  bool contains(T value) => throw UnimplementedError('lesson 13, exercise 3');

  /// Whether the two ranges share at least one value.
  bool overlaps(Range<T> other) =>
      throw UnimplementedError('lesson 13, exercise 3');

  /// The common part of the two ranges, or null when they do not overlap.
  Range<T>? intersect(Range<T> other) =>
      throw UnimplementedError('lesson 13, exercise 3');

  @override
  bool operator ==(Object other) =>
      other is Range<T> && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '[$start, $end]';
}
