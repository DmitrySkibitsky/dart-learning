/// Exercise 4: collects the items added during one synchronous run of code and hands them to
/// [onFlush] as one batch, like `nextTick` in Vue.
///
/// - [add] never calls [onFlush] synchronously; several [add] calls in a row produce one call.
/// - A batch is flushed before any event (timer, I/O) that was already waiting when [add] was
///   called.
/// - [onFlush] gets an unmodifiable list; the batcher never changes a list it has handed out.
/// - Items added from inside [onFlush] go into the next batch.
/// - [flushed] completes after the batch pending at the time of the call has been handed to
///   [onFlush]; with nothing pending it is an already completed future.
class Batcher<T> {
  Batcher(this.onFlush);

  final void Function(List<T> batch) onFlush;

  /// The number of items waiting for the next flush.
  int get pending {
    throw UnimplementedError('lesson 16, exercise 4');
  }

  Future<void> get flushed {
    throw UnimplementedError('lesson 16, exercise 4');
  }

  void add(T item) {
    throw UnimplementedError('lesson 16, exercise 4');
  }
}
