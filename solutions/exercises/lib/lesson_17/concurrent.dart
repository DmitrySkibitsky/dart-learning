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
  if (concurrency < 1) {
    throw ArgumentError.value(concurrency, 'concurrency', 'must be at least 1');
  }
  final list = items.toList();
  final results = List<R?>.filled(list.length, null);
  var next = 0;
  var failed = false;

  // Workers share `next` without a lock: only one runs at a time, and `next++` has no await.
  Future<void> worker() async {
    while (!failed && next < list.length) {
      final index = next++;
      try {
        results[index] = await task(list[index]);
      } catch (_) {
        failed = true;
        rethrow;
      }
    }
  }

  final workers = concurrency < list.length ? concurrency : list.length;
  await Future.wait([for (var i = 0; i < workers; i++) worker()], eagerError: true);
  return [for (final r in results) r as R];
}
