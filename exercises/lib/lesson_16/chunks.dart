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
  throw UnimplementedError('lesson 16, exercise 3');
}
