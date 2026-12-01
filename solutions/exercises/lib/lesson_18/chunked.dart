/// Exercise 3: groups the events of [source] into lists of [size] events.
///
/// The last list may be shorter; an empty list is never sent. Errors of [source] are passed on.
/// The stream is lazy (nothing is read from [source] before someone listens) and cancelling it
/// cancels the subscription to [source]. Throws an [ArgumentError] when [size] is less than 1.
Stream<List<T>> chunked<T>(Stream<T> source, int size) {
  // Checked here, not in the generator, so that a wrong size fails at the call.
  if (size < 1) throw ArgumentError.value(size, 'size', 'must be at least 1');
  return _chunked(source, size);
}

Stream<List<T>> _chunked<T>(Stream<T> source, int size) async* {
  var chunk = <T>[];
  await for (final value in source) {
    chunk.add(value);
    if (chunk.length == size) {
      yield chunk;
      chunk = <T>[];
    }
  }
  if (chunk.isNotEmpty) yield chunk;
}
