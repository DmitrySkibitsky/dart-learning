/// Exercise 3: groups the events of [source] into lists of [size] events.
///
/// The last list may be shorter; an empty list is never sent. Errors of [source] are passed on.
/// The stream is lazy (nothing is read from [source] before someone listens) and cancelling it
/// cancels the subscription to [source]. Throws an [ArgumentError] when [size] is less than 1.
Stream<List<T>> chunked<T>(Stream<T> source, int size) {
  throw UnimplementedError('lesson 18, exercise 3');
}
