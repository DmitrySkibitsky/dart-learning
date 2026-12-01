/// Exercise 3: runs [task] for every item of [items], at most [concurrency] at a time, and
/// returns the results in the order of [items].
///
/// A new task starts as soon as a running one finishes, not when a whole group has finished.
/// The first failing task fails the returned future, and no new task starts after it. Throws an
/// [ArgumentError] (as a failed future) when [concurrency] is less than 1.
Future<List<R>> mapConcurrent<T, R>(
  Iterable<T> items,
  Future<R> Function(T item) task, {
  required int concurrency,
}) async {
  throw UnimplementedError('lesson 17, exercise 3');
}
