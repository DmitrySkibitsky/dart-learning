import 'dart:async';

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

  List<T> _pending = [];

  /// Non-null while a flush is scheduled; one microtask serves every [add] until it runs.
  Completer<void>? _scheduled;

  /// The number of items waiting for the next flush.
  int get pending => _pending.length;

  Future<void> get flushed => _scheduled?.future ?? Future.value();

  void add(T item) {
    _pending.add(item);
    if (_scheduled == null) {
      _scheduled = Completer<void>();
      scheduleMicrotask(_flush);
    }
  }

  void _flush() {
    final batch = _pending;
    final done = _scheduled!;
    // Reset first, so that add() calls made by onFlush schedule the next batch.
    _pending = [];
    _scheduled = null;
    try {
      onFlush(List.unmodifiable(batch));
    } finally {
      done.complete();
    }
  }
}
