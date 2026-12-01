/// Exercise 3a: case conversions on any [String].
extension StringCasing on String {
  /// The first character upper-cased, the rest unchanged: `hello world` → `Hello world`.
  /// The empty string stays empty.
  String capitalize() =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';

  /// `userId` → `user_id`, `HTTPServer` → `h_t_t_p_server`, `already_snake` unchanged:
  /// every upper-case letter becomes `_` plus its lower case, except at the very start.
  String toSnakeCase() => replaceAllMapped(
    RegExp('[A-Z]'),
    (m) => m.start == 0 ? m[0]!.toLowerCase() : '_${m[0]!.toLowerCase()}',
  );
}

/// Exercise 3b: works on a nullable receiver, so it can be called on `null` without `?.`.
extension NullableStringBlank on String? {
  /// True for `null`, the empty string and whitespace only.
  bool get isNullOrBlank {
    final self = this;
    return self == null || self.trim().isEmpty;
  }
}

/// Exercise 3c: statistics on any iterable of ints (lists, sets, `map` results).
extension IntStats on Iterable<int> {
  /// 0 for an empty iterable.
  int get sum => fold(0, (total, value) => total + value);

  /// null for an empty iterable.
  double? get average => isEmpty ? null : sum / length;
}

/// Exercise 3d: a generic extension: works for a list of any element type.
extension Chunked<T> on List<T> {
  /// Consecutive pieces of [size] elements; the last one may be shorter.
  /// `[1, 2, 3, 4, 5].chunked(2)` → `[[1, 2], [3, 4], [5]]`. Throws an [ArgumentError] for
  /// `size < 1`.
  List<List<T>> chunked(int size) {
    if (size < 1) throw ArgumentError.value(size, 'size', 'must be positive');
    return [
      for (var start = 0; start < length; start += size)
        sublist(start, start + size < length ? start + size : length),
    ];
  }
}
