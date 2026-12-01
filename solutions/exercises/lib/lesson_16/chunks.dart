/// Exercise 3: applies [convert] to every item of [items] and returns the results in order,
/// running at most [chunkSize] conversions per turn of the event loop.
///
/// Between chunks it yields to the event queue, so timers, I/O and (in Flutter) frames that are
/// waiting get to run before the next chunk. Throws an [ArgumentError] (as a failed future) when
/// [chunkSize] is less than 1.
Future<List<R>> mapInChunks<T, R>(
  List<T> items,
  R Function(T item) convert, {
  int chunkSize = 100,
}) async {
  if (chunkSize < 1) {
    throw ArgumentError.value(chunkSize, 'chunkSize', 'must be at least 1');
  }
  final results = <R>[];
  for (var start = 0; start < items.length; start += chunkSize) {
    if (start > 0) {
      // An event, not a microtask: `await null` would let only microtasks run in between.
      await Future<void>(() {});
    }
    final end = start + chunkSize < items.length ? start + chunkSize : items.length;
    for (var i = start; i < end; i++) {
      results.add(convert(items[i]));
    }
  }
  return results;
}
