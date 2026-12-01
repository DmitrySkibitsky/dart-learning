/// Exercise 2: collects the events of [source] up to and including the first one for which
/// [isLast] returns true, then cancels the subscription ([source] may never end).
///
/// When [source] ends first, returns everything it sent. An error event fails the future.
Future<List<T>> takeUntil<T>(Stream<T> source, bool Function(T value) isLast) async {
  throw UnimplementedError('lesson 18, exercise 2');
}
