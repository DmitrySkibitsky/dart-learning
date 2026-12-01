/// Exercise 3a: case conversions on any [String].
extension StringCasing on String {
  /// The first character upper-cased, the rest unchanged: `hello world` → `Hello world`.
  /// The empty string stays empty.
  String capitalize() => throw UnimplementedError('lesson 10, exercise 3');

  /// `userId` → `user_id`, `HTTPServer` → `h_t_t_p_server`, `already_snake` unchanged:
  /// every upper-case letter becomes `_` plus its lower case, except at the very start.
  String toSnakeCase() => throw UnimplementedError('lesson 10, exercise 3');
}

/// Exercise 3b: works on a nullable receiver, so it can be called on `null` without `?.`.
extension NullableStringBlank on String? {
  /// True for `null`, the empty string and whitespace only.
  bool get isNullOrBlank => throw UnimplementedError('lesson 10, exercise 3');
}

/// Exercise 3c: statistics on any iterable of ints (lists, sets, `map` results).
extension IntStats on Iterable<int> {
  /// 0 for an empty iterable.
  int get sum => throw UnimplementedError('lesson 10, exercise 3');

  /// null for an empty iterable.
  double? get average => throw UnimplementedError('lesson 10, exercise 3');
}

/// Exercise 3d: a generic extension: works for a list of any element type.
extension Chunked<T> on List<T> {
  /// Consecutive pieces of [size] elements; the last one may be shorter.
  /// `[1, 2, 3, 4, 5].chunked(2)` → `[[1, 2], [3, 4], [5]]`. Throws an [ArgumentError] for
  /// `size < 1`.
  List<List<T>> chunked(int size) =>
      throw UnimplementedError('lesson 10, exercise 3');
}
