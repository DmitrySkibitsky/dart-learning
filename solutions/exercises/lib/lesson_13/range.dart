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
    if (start.compareTo(end) > 0) {
      throw ArgumentError('start $start is after end $end');
    }
  }

  final T start;
  final T end;

  /// Whether [value] lies within the range, ends included.
  bool contains(T value) =>
      start.compareTo(value) <= 0 && value.compareTo(end) <= 0;

  /// Whether the two ranges share at least one value.
  bool overlaps(Range<T> other) =>
      start.compareTo(other.end) <= 0 && other.start.compareTo(end) <= 0;

  /// The common part of the two ranges, or null when they do not overlap.
  Range<T>? intersect(Range<T> other) {
    if (!overlaps(other)) return null;
    final from = start.compareTo(other.start) >= 0 ? start : other.start;
    final to = end.compareTo(other.end) <= 0 ? end : other.end;
    return Range(from, to);
  }

  @override
  bool operator ==(Object other) =>
      other is Range<T> && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => '[$start, $end]';
}
